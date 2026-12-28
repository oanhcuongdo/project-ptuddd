import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/health_profile.dart';
import '../domain/profile_repository.dart';
import '../domain/profile_time.dart';
import '../domain/schedule_block.dart';
import 'profile_form.dart';
import 'schedule_editor.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.repository,
    this.plannerPageBuilder,
    this.recommendationsPageBuilder,
  });

  final ProfileRepository repository;
  final WidgetBuilder? plannerPageBuilder;
  final Widget Function(HealthProfile)? recommendationsPageBuilder;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);
  HealthProfile? _profile;
  List<ScheduleBlock> _blocks = [];
  bool _loadFailed = false;
  bool _deleting = false;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await widget.repository.load();
      if (!mounted) return;
      setState(() {
        _profile = result.profile;
        _blocks = result.blocks.toList();
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _saveProfile(HealthProfile profile) async {
    await widget.repository.saveProfile(profile);
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _editBlock({
    required bool manual,
    ScheduleBlock? existing,
  }) async {
    final saved = await showDialog<ScheduleBlock>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => ScheduleEditor(
        timeZone: profileLocation(_profile?.timeZone) != null
            ? _profile!.timeZone!
            : defaultProfileZone,
        isManual: manual,
        initialBlock: existing,
        save: widget.repository.saveBlock,
      ),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _blocks = [
        for (final block in _blocks)
          if (block.id != saved.id) block,
        saved,
      ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    });
  }

  Future<void> _deleteBlock(ScheduleBlock block) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        icon: const AppIconBadge(
          icon: Icons.delete_outline_rounded,
          color: AppColors.danger,
          background: AppColors.dangerSoft,
          size: 46,
          iconSize: 24,
        ),
        title: const Text('Xóa khoảng lịch?'),
        content: Text(block.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.repository.deleteBlock(block.id);
      if (mounted) {
        setState(() => _blocks.removeWhere((item) => item.id == block.id));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể xóa khoảng lịch. Hãy thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _openManual() {
    _tabs.animateTo(2);
    setState(() => _selectedTab = 2);
  }

  Future<void> _openRecommendations(Widget page) async {
    final reviewProfile = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => page));
    if (!mounted || reviewProfile != true) return;
    _tabs.animateTo(0);
    setState(() => _selectedTab = 0);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ và lịch'),
        actions: [
          if (widget.recommendationsPageBuilder case final buildRecommendations?
              when profile != null)
            IconButton(
              tooltip: 'Xem gợi ý',
              onPressed: () =>
                  _openRecommendations(buildRecommendations(profile)),
              icon: const Icon(Icons.tips_and_updates_outlined),
            ),
          if (widget.plannerPageBuilder case final buildPlanner?)
            IconButton(
              tooltip: 'Lập lịch tuần',
              onPressed: () => Navigator.of(
                context,
              ).push<void>(MaterialPageRoute(builder: buildPlanner)),
              icon: const Icon(Icons.calendar_month_outlined),
            ),
        ],
        bottom: profile == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TabBar(
                      controller: _tabs,
                      onTap: (i) => setState(() => _selectedTab = i),
                      labelColor: AppColors.featureProfile,
                      unselectedLabelColor: AppColors.textSecondary,
                      indicator: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: AppColors.featureProfile.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      tabs: const [
                        Tab(text: 'Hồ sơ'),
                        Tab(text: 'Lịch bận'),
                        Tab(text: 'Lịch thủ công'),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      body: SafeArea(
        child: profile == null
            ? Center(
                child: _loadFailed
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: AppSurfaceCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIconBadge(
                                  icon: Icons.cloud_off_outlined,
                                  color: AppColors.danger,
                                  background: AppColors.dangerSoft,
                                  size: 48,
                                  iconSize: 24,
                                ),
                                const SizedBox(height: 12),
                                const Text('Không thể tải hồ sơ và lịch.'),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () {
                                    setState(() => _loadFailed = false);
                                    _load();
                                  },
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : const CircularProgressIndicator(),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: IndexedStack(
                    index: _selectedTab,
                    children: [
                      ProfileForm(
                        initialProfile: profile,
                        save: _saveProfile,
                        openManualSchedule: _openManual,
                      ),
                      _scheduleList(manual: false),
                      _scheduleList(manual: true),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _scheduleList({required bool manual}) {
    final blocks = _blocks
        .where((block) => (block.kind == ScheduleKind.manual) == manual)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SmoothEntrance(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (manual) ...[
                const AppNoticeBanner(
                  tone: AppBannerTone.info,
                  icon: Icons.edit_calendar_outlined,
                  message:
                      'Tự đặt giờ cho hoạt động của bạn, kể cả khi chưa đủ thông tin gợi ý.',
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                onPressed: _deleting ? null : () => _editBlock(manual: manual),
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  manual ? 'Thêm lịch thủ công' : 'Thêm khoảng bận',
                ),
              ),
              const SizedBox(height: 14),
              if (blocks.isEmpty)
                AppEmptyState(
                  icon: manual
                      ? Icons.edit_calendar_outlined
                      : Icons.event_busy_outlined,
                  title: 'Chưa có khoảng lịch.',
                  description: manual
                      ? 'Thêm khung giờ riêng để chủ động sắp xếp hoạt động.'
                      : 'Thêm giờ học, ca làm việc hoặc khoảng bận cố định của bạn.',
                  color: AppColors.featureProfile,
                  background: AppColors.featureProfileSoft,
                )
              else
                for (final block in blocks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppSurfaceCard(
                      onTap: _deleting
                          ? null
                          : () => _editBlock(manual: manual, existing: block),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          AppIconBadge(
                            icon: block.kind == ScheduleKind.work
                                ? Icons.work_outline_rounded
                                : (manual
                                      ? Icons.event_note_rounded
                                      : Icons.event_busy_outlined),
                            color: block.kind == ScheduleKind.work
                                ? AppColors.streakAccent
                                : AppColors.featureProfile,
                            background: block.kind == ScheduleKind.work
                                ? AppColors.streakSoft
                                : AppColors.featureProfileSoft,
                            size: 40,
                            iconSize: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  block.title,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _describe(block),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Xóa ${block.title}',
                            onPressed: _deleting
                                ? null
                                : () => _deleteBlock(block),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  String _describe(ScheduleBlock block) {
    final start = block.localStart;
    final end = block.localEnd;
    return [
      if (block.kind == ScheduleKind.work) 'Ca làm việc',
      '${calendarDateKey(start)} · ${clockLabel(start.hour * 60 + start.minute)}–${clockLabel(end.hour * 60 + end.minute)}'
          '${calendarDate(start) == calendarDate(end) ? '' : ' ngày hôm sau'}',
      block.timeZone,
      if (block.travelMinutes > 0)
        'Đi lại ${block.travelMinutes} phút mỗi chiều',
      if (block.repeatsWeekly) 'Lặp hằng tuần',
      if (block.exceptionDates.isNotEmpty)
        'Ngoại lệ ${block.exceptionDates.map(calendarDateKey).join(', ')}',
    ].join(' · ');
  }
}
