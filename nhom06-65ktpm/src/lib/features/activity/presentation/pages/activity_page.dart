import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/activity_session.dart';
import '../../domain/repositories/activity_repository.dart';
import '../controllers/activity_controller.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({
    super.key,
    required this.repository,
    required this.ownerUid,
    this.initialActivityName,
  });

  final ActivityRepository repository;
  final String ownerUid;
  final String? initialActivityName;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with WidgetsBindingObserver {
  late final ActivityController _controller;
  final _manualDurationController = TextEditingController();
  final _clockTick = ValueNotifier<DateTime>(DateTime.now());
  StreamSubscription<Position>? _positionSubscription;
  Timer? _clock;
  bool _requestingLocation = false;

  static const _standardActivities = [
    'Chạy bộ',
    'Đi bộ',
    'Đạp xe',
    'Yoga',
    'Bơi',
    'Hoạt động khác',
  ];
  late final _activities = [
    if (widget.initialActivityName case final name?
        when !_standardActivities.contains(name))
      name,
    ..._standardActivities,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = ActivityController(
      repository: widget.repository,
      ownerUid: widget.ownerUid,
    );
    if (widget.initialActivityName case final name?) {
      _controller.setActivityName(name);
    }
    _controller.loadSessions();
    // Chỉ cập nhật đồng hồ cục bộ khi đang ghi GPS, tránh rebuild toàn trang mỗi giây.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _controller.tracker.status == ActivityStatus.recording) {
        _clockTick.value = DateTime.now();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _clock?.cancel();
    _clockTick.dispose();
    _controller.dispose();
    _manualDurationController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_controller.tracker.status == ActivityStatus.recording) {
        _controller.pauseGps(DateTime.now());
        _positionSubscription?.cancel();
        _positionSubscription = null;
        _controller.setGpsStatus('Đã tạm dừng khi rời màn hình');
      }
    }
  }

  Future<String?> _locationProblem() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Dịch vụ vị trí đang tắt';
      }
      if (!mounted) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && mounted) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return 'Hãy cho phép dùng vị trí để ghi quãng đường.';
      }
      return null;
    } catch (_) {
      return 'Chưa lấy được vị trí. Bạn vẫn có thể nhập buổi tập.';
    }
  }

  bool get _canRecordHere {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return mounted &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        ModalRoute.of(context)?.isCurrent != false;
  }

  Future<void> _beginRecording({required bool resume}) async {
    if (_requestingLocation) return;
    setState(() => _requestingLocation = true);
    try {
      final problem = await _locationProblem();
      final expectedStatus = resume
          ? ActivityStatus.paused
          : ActivityStatus.idle;
      if (!_canRecordHere || _controller.tracker.status != expectedStatus) {
        return;
      }
      if (problem != null) {
        _controller.setGpsStatus(problem);
        return;
      }

      final now = DateTime.now();
      if (resume) {
        _controller.resumeGps(now);
      } else {
        _controller.startGps(now);
      }
      _clockTick.value = now;
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.best,
              distanceFilter: 5,
            ),
          ).listen(
            (position) {
              if (!_canRecordHere ||
                  _controller.tracker.status != ActivityStatus.recording) {
                return;
              }
              _controller.setGpsStatus('Đang ghi buổi tập');
              _controller.addGpsPoint(
                GpsPoint(
                  latitude: position.latitude,
                  longitude: position.longitude,
                  accuracyMeters: position.accuracy,
                  recordedAt: position.timestamp,
                ),
              );
            },
            onError: (_) {
              if (mounted &&
                  _controller.tracker.status == ActivityStatus.recording) {
                _controller.tracker.breakSegment();
                _controller.setGpsStatus('Chưa nhận được vị trí');
              }
            },
          );
    } catch (_) {
      if (mounted && _controller.tracker.status == ActivityStatus.recording) {
        _pauseGps();
        _controller.setGpsStatus(
          'Chưa lấy được vị trí. Bạn vẫn có thể nhập buổi tập.',
        );
      }
    } finally {
      if (mounted) setState(() => _requestingLocation = false);
    }
  }

  void _pauseGps() {
    final now = DateTime.now();
    _controller.pauseGps(now);
    _clockTick.value = now;
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  void _stopGps() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    final now = DateTime.now();
    _controller.stopGps(now);
    _clockTick.value = now;
  }

  Future<void> _saveGpsSession() async {
    await _controller.saveGpsSession(DateTime.now());
  }

  Future<void> _saveManualSession() async {
    final duration = int.tryParse(_manualDurationController.text);
    if (duration == null || duration <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập thời lượng lớn hơn 0 phút'),
        ),
      );
      return;
    }
    await _controller.saveManualSession(
      durationMinutes: duration,
      date: DateTime.now(),
    );
  }

  static IconData _iconForActivity(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('chạy')) return Icons.directions_run_rounded;
    if (lower.contains('đi bộ')) return Icons.directions_walk_rounded;
    if (lower.contains('đạp xe')) return Icons.directions_bike_rounded;
    if (lower.contains('yoga')) return Icons.self_improvement_rounded;
    if (lower.contains('bơi')) return Icons.pool_rounded;
    return Icons.fitness_center_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nhật ký vận động')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final status = _controller.tracker.status;
            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 720;
                final hPad = AppBreakpoints.horizontalPadding(
                  constraints.maxWidth,
                );

                final trackerColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildActivityConfigCard(theme),
                    const SizedBox(height: 12),
                    _buildLiveTrackerCard(theme, status),
                    if (_controller.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      AppNoticeBanner(
                        message: _controller.errorMessage!,
                        tone: AppBannerTone.danger,
                        liveRegion: true,
                      ),
                    ],
                  ],
                );

                final rightColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildManualEntryCard(theme),
                    const SizedBox(height: 16),
                    _buildHistorySection(theme),
                  ],
                );

                return ListView(
                  padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: SmoothEntrance(
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 6, child: trackerColumn),
                                    const SizedBox(width: 18),
                                    Expanded(flex: 5, child: rightColumn),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    trackerColumn,
                                    const SizedBox(height: 14),
                                    rightColumn,
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildActivityConfigCard(ThemeData theme) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            icon: _iconForActivity(_controller.activityName),
            title: 'Thông tin buổi tập',
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('activity-name'),
            initialValue: _controller.activityName,
            decoration: InputDecoration(
              labelText: 'Môn vận động',
              isDense: true,
              prefixIcon: Icon(
                _iconForActivity(_controller.activityName),
                size: 20,
                color: AppColors.featureActivity,
              ),
            ),
            items: _activities
                .map(
                  (name) => DropdownMenuItem(value: name, child: Text(name)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) _controller.setActivityName(value);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('activity-feeling'),
            decoration: const InputDecoration(
              labelText: 'Cảm nhận',
              hintText: 'Ví dụ: thoải mái, mệt nhẹ',
              isDense: true,
              prefixIcon: Icon(Icons.mood_outlined, size: 20),
            ),
            onChanged: _controller.setFeeling,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTrackerCard(ThemeData theme, ActivityStatus status) {
    final (statusIcon, heroGradient) = switch (status) {
      ActivityStatus.recording => (
        Icons.gps_fixed_rounded,
        AppGradients.habitsHero,
      ),
      ActivityStatus.paused => (
        Icons.pause_circle_outline_rounded,
        AppGradients.nutritionHero,
      ),
      ActivityStatus.stopped => (
        Icons.flag_outlined,
        AppGradients.insightsHero,
      ),
      ActivityStatus.idle => (
        Icons.my_location_rounded,
        AppGradients.activityHero,
      ),
    };

    final distanceStr =
        '${_controller.tracker.estimatedDistanceMeters.toStringAsFixed(0)} m';

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      borderColor: status == ActivityStatus.recording
          ? AppColors.success.withValues(alpha: 0.45)
          : AppColors.featureActivity.withValues(alpha: 0.22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            gradient: heroGradient,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            radius: AppRadii.md,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(statusIcon, size: 17, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _controller.gpsStatus,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Cô lập repaint chỉ cho vùng đồng hồ số khi đang chạy
                RepaintBoundary(
                  child: ValueListenableBuilder<DateTime>(
                    valueListenable: _clockTick,
                    builder: (context, tickNow, _) {
                      final duration = _controller.tracker.durationAt(tickNow);
                      final timeStr =
                          '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
                      return Text(
                        timeStr,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.straighten_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        distanceStr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const Key('gps-start'),
                  onPressed:
                      status == ActivityStatus.idle && !_requestingLocation
                      ? () => _beginRecording(resume: false)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.featureActivity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 11,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 18),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text('Bắt đầu', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('gps-pause-resume'),
                  onPressed: status == ActivityStatus.recording
                      ? _pauseGps
                      : status == ActivityStatus.paused && !_requestingLocation
                      ? () => _beginRecording(resume: true)
                      : null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 11,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        status == ActivityStatus.paused
                            ? Icons.play_circle_outline_rounded
                            : Icons.pause_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          status == ActivityStatus.paused ? 'Tiếp tục' : 'Tạm dừng',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('gps-stop'),
                  onPressed:
                      status == ActivityStatus.recording ||
                          status == ActivityStatus.paused
                      ? _stopGps
                      : null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 11,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.stop_rounded, size: 18),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text('Dừng', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: AppMotion.fast,
            curve: AppMotion.standard,
            child: status == ActivityStatus.stopped
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),
                      const Divider(),
                      CheckboxListTile(
                        key: const Key('save-route'),
                        contentPadding: EdgeInsets.zero,
                        value: _controller.routeSaved,
                        onChanged: _controller.isLoading
                            ? null
                            : (value) =>
                                  _controller.setRouteSaved(value ?? false),
                        title: const Text('Lưu tuyến đường'),
                        subtitle: const Text(
                          'Chỉ lưu tọa độ khi bạn chủ động chọn',
                        ),
                      ),
                      const SizedBox(height: 4),
                      FilledButton.icon(
                        key: const Key('save-gps-session'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.featureActivity,
                        ),
                        onPressed: _controller.isLoading
                            ? null
                            : _saveGpsSession,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Lưu buổi tập'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('cancel-gps-session'),
                        onPressed: _controller.isLoading
                            ? null
                            : _controller.resetGps,
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Hủy / Đặt lại phiên'),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildManualEntryCard(ThemeData theme) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            icon: Icons.edit_note_rounded,
            title: 'Hoặc nhập thủ công',
            subtitle: 'Nhập thời lượng tập',
            color: AppColors.primary,
            background: AppColors.primarySoft,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('manual-duration'),
            controller: _manualDurationController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Thời lượng (phút)',
              isDense: true,
              prefixIcon: Icon(Icons.timer_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('save-manual-session'),
            onPressed: _controller.isLoading ? null : _saveManualSession,
            icon: const Icon(Icons.add_task_rounded, size: 18),
            label: const Text('Lưu nhật ký thủ công'),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(ThemeData theme) {
    final sessions = _controller.sessions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          icon: Icons.history_rounded,
          title: 'Lịch sử',
          subtitle: 'Các buổi tập đã ghi nhận',
          color: AppColors.featureActivity,
          background: AppColors.featureActivitySoft,
          trailing: AppStatusPill(
            label: '${sessions.length} buổi',
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
          ),
        ),
        const SizedBox(height: 10),
        if (_controller.isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (sessions.isEmpty)
          const AppEmptyState(
            icon: Icons.directions_run_rounded,
            title: 'Chưa có buổi tập nào',
            description:
                'Bấm Bắt đầu để ghi buổi tập hoặc nhập thời lượng đã tập.',
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
          )
        else
          for (final session in sessions)
            RepaintBoundary(
              key: ValueKey(session.id),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      AppIconBadge(
                        icon: _iconForActivity(session.activityName),
                        color: AppColors.featureActivity,
                        background: AppColors.featureActivitySoft,
                        size: 40,
                        iconSize: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.activityName,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${(session.durationSeconds / 60).round()} phút'
                              '${session.feeling.isEmpty ? '' : ' • ${session.feeling}'}'
                              '${session.routeSaved ? ' • Có tuyến đường' : ' • Không lưu tuyến'}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (session.estimatedDistanceMeters > 0) ...[
                        const SizedBox(width: 8),
                        AppStatusPill(
                          label:
                              '${session.estimatedDistanceMeters.toStringAsFixed(0)} m',
                          icon: Icons.route_outlined,
                          color: AppColors.featureActivity,
                          background: AppColors.featureActivitySoft,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
