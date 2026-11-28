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
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _clock?.cancel();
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
        _controller.setGpsStatus('GPS đã tạm dừng khi ra nền');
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
        return 'Quyền GPS bị từ chối';
      }
      return null;
    } catch (_) {
      return 'Không thể truy cập GPS. Bạn có thể nhập nhật ký thủ công.';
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
              _controller.setGpsStatus('Đang ghi GPS');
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
                _controller.setGpsStatus('Mất tín hiệu GPS');
              }
            },
          );
    } catch (_) {
      if (mounted && _controller.tracker.status == ActivityStatus.recording) {
        _pauseGps();
        _controller.setGpsStatus(
          'Không thể ghi GPS. Bạn có thể nhập thủ công.',
        );
      }
    } finally {
      if (mounted) setState(() => _requestingLocation = false);
    }
  }

  void _pauseGps() {
    _controller.pauseGps(DateTime.now());
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  void _stopGps() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _controller.stopGps(DateTime.now());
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final now = DateTime.now();
        final duration = _controller.tracker.durationAt(now);
        final status = _controller.tracker.status;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Nhật ký vận động')),
          body: SafeArea(
            child: LayoutBuilder(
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
                    _buildLiveTrackerCard(theme, duration, status),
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildActivityConfigCard(ThemeData theme) {
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            icon: _iconForActivity(_controller.activityName),
            title: 'Thông tin buổi tập',
            subtitle: 'Chọn môn vận động và ghi lại cảm nhận sau buổi tập',
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: const Key('activity-name'),
            initialValue: _controller.activityName,
            decoration: InputDecoration(
              labelText: 'Môn vận động',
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
          const SizedBox(height: 12),
          TextField(
            key: const Key('activity-feeling'),
            decoration: const InputDecoration(
              labelText: 'Cảm nhận',
              hintText: 'Ví dụ: thoải mái, mệt nhẹ',
              prefixIcon: Icon(Icons.mood_outlined, size: 20),
            ),
            onChanged: _controller.setFeeling,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTrackerCard(
    ThemeData theme,
    Duration duration,
    ActivityStatus status,
  ) {
    final (badgeColor, badgeBg, statusIcon) = switch (status) {
      ActivityStatus.recording => (
        AppColors.success,
        AppColors.successSoft,
        Icons.gps_fixed_rounded,
      ),
      ActivityStatus.paused => (
        AppColors.warning,
        AppColors.warningSoft,
        Icons.pause_circle_outline_rounded,
      ),
      ActivityStatus.stopped => (
        AppColors.info,
        AppColors.infoSoft,
        Icons.flag_outlined,
      ),
      ActivityStatus.idle => (
        AppColors.featureActivity,
        AppColors.featureActivitySoft,
        Icons.my_location_rounded,
      ),
    };

    final timeStr =
        '${duration.inMinutes.toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
    final distanceStr =
        '${_controller.tracker.estimatedDistanceMeters.toStringAsFixed(0)} m';

    return AppSurfaceCard(
      borderColor: status == ActivityStatus.recording
          ? AppColors.success.withValues(alpha: 0.45)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: statusIcon,
                color: badgeColor,
                background: badgeBg,
                size: 34,
                iconSize: 18,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _controller.gpsStatus,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedContainer(
            duration: AppMotion.medium,
            curve: AppMotion.standard,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: status == ActivityStatus.recording
                  ? AppColors.successSoft.withValues(alpha: 0.5)
                  : AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: status == ActivityStatus.recording
                    ? AppColors.success.withValues(alpha: 0.25)
                    : AppColors.borderSubtle,
              ),
            ),
            child: Column(
              children: [
                Text(
                  timeStr,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                AppStatusPill(
                  label: distanceStr,
                  icon: Icons.straighten_rounded,
                  color: AppColors.featureActivity,
                  background: AppColors.surface,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 18),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text('Start', overflow: TextOverflow.ellipsis),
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
                      vertical: 12,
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
                          status == ActivityStatus.paused ? 'Resume' : 'Pause',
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
                      vertical: 12,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.stop_rounded, size: 18),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text('Stop', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.standard,
            child: status == ActivityStatus.stopped
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),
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
                        onPressed: _controller.isLoading
                            ? null
                            : _saveGpsSession,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Lưu phiên'),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            icon: Icons.edit_note_rounded,
            title: 'Hoặc nhập thủ công',
            subtitle: 'Ghi nhanh thời lượng tập không cần bật GPS',
            color: AppColors.primary,
            background: AppColors.primarySoft,
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('manual-duration'),
            controller: _manualDurationController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Thời lượng (phút)',
              prefixIcon: Icon(Icons.timer_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 12),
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
        const SizedBox(height: 12),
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
                'Bắt đầu phiên GPS hoặc nhập thời lượng thủ công để lưu lại quá trình vận động.',
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
          )
        else
          for (final session in sessions)
            Padding(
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
      ],
    );
  }
}
