import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../../profile/domain/profile_repository.dart';
import '../../profile/domain/profile_time.dart';
import '../domain/weekly_plan.dart';
import '../domain/weekly_plan_repository.dart';
import '../domain/weekly_planner.dart';
import 'plan_item_editor.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({
    super.key,
    required this.profileRepository,
    required this.repository,
    required this.planner,
    required this.profilePageBuilder,
    required this.journalPageBuilder,
    this.onPlanChanged,
    this.now = DateTime.now,
  });

  final ProfileRepository profileRepository;
  final WeeklyPlanRepository repository;
  final WeeklyPlanner planner;
  final WidgetBuilder profilePageBuilder;
  final Widget Function(PlanItem) journalPageBuilder;
  final Future<void> Function()? onPlanChanged;
  final DateTime Function() now;

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  PlannerCalendar? _calendar;
  WeeklyPlan? _approved;
  List<PlanItem>? _draft;
  List<String> _notices = const [];
  int _selectedDay = 0;
  bool _busy = false;
  bool _needsReload = false;
  String? _message;

  PlanWeek get _week => _calendar!.week;
  List<PlanItem> get _items => _draft ?? _approved?.items ?? const [];
  bool get _weekHasTimeLeft => _week.interval.end.isAfter(widget.now());
  bool get _usesManualPlanning =>
      _calendar!.profileData.profile.requiresProfessionalGuidance;

  int _dayOffset(PlanWeek week, DateTime instant) =>
      calendarDate(week.local(instant))
          .difference(week.monday)
          .inDays
          .clamp(0, 6)
          .toInt();

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _zone(ProfileData data) =>
      profileLocation(data.profile.timeZone) == null
      ? defaultProfileZone
      : data.profile.timeZone!;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on PlannerSaveException catch (error) {
      if (mounted) {
        setState(() {
          _message = error.message;
          if (error is PlannerVersionConflict) _needsReload = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Không thể tải hoặc lưu lịch tuần. Hãy thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load([DateTime? selectedWeek]) => _run(() async {
    final profile = await widget.profileRepository.load();
    final now = widget.now();
    final zone = _zone(profile);
    final week = selectedWeek == null
        ? PlanWeek.containing(now, zone)
        : PlanWeek(selectedWeek, zone);
    final plan = await widget.repository.load(week);
    if (!mounted) return;
    final selectedDay = _calendar?.week.monday == week.monday
        ? _selectedDay
        : _dayOffset(week, now);
    setState(() {
      _calendar = PlannerCalendar(week, profile);
      _approved = plan;
      _selectedDay = selectedDay;
      _notices = const [];
      _needsReload = false;
    });
  });

  Future<void> _openProfile() async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: widget.profilePageBuilder));
    if (!mounted) return;
    if (_draft == null) {
      await _load(_calendar?.week.monday);
    } else {
      await _run(() async {
        final profile = await widget.profileRepository.load();
        if (!mounted) return;
        setState(
          () => _calendar = PlannerCalendar(
            PlanWeek(_week.monday, _zone(profile)),
            profile,
          ),
        );
      });
    }
  }

  Future<void> _generate() => _run(() async {
    final fresh = await widget.profileRepository.load();
    if (!mounted) return;
    final calendar = PlannerCalendar(
      PlanWeek(_week.monday, _zone(fresh)),
      fresh,
    );
    final current = _items;
    final suggestion = await widget.planner.generate(
      calendar: calendar,
      current: current,
      now: widget.now(),
    );
    if (!mounted) return;
    final existingIds = current.map((item) => item.id).toSet();
    final added = suggestion.items
        .where((item) => !existingIds.contains(item.id))
        .toList(growable: false);
    setState(() {
      _calendar = calendar;
      if (added.isNotEmpty) {
        _draft = suggestion.items;
        final visibleDay = calendar.week.dayInterval(_selectedDay);
        if (!added.any((item) => intervalsOverlap(item.interval, visibleDay))) {
          _selectedDay = _dayOffset(calendar.week, added.first.startsAt);
        }
      }
      _notices = [
        ...suggestion.notices,
        if (added.isEmpty && suggestion.notices.isEmpty) 'Chưa xếp được hoạt động mới. Bạn có thể chọn tuần khác hoặc tự thêm hoạt động.',
      ];
    });
  });

  Future<void> _approve() => _run(() async {
    final draft = _draft!;
    final fresh = await widget.profileRepository.load();
    if (!mounted) return;
    final calendar = PlannerCalendar(
      PlanWeek(_week.monday, _zone(fresh)),
      fresh,
    );
    setState(() => _calendar = calendar);
    final now = widget.now();
    final existing = {
      for (final item in _approved?.items ?? <PlanItem>[]) item.id: item,
    };
    final futureItems = <PlanItem>[];
    for (final item in draft) {
      if (item.recorded) continue;
      if (item.hasStarted(now)) {
        final old = existing[item.id];
        if (old != null &&
            old.startsAt == item.startsAt &&
            old.endsAt == item.endsAt) {
          continue;
        }
        throw PlannerSaveException(
          '${item.title} đã tới giờ. Hãy đổi giờ, khóa các mục muốn giữ rồi tạo lại gợi ý, hoặc bỏ mục này.',
        );
      }
      final conflict = calendar.conflictFor(item, draft);
      if (conflict != null) {
        throw PlannerSaveException('${item.title} · $conflict');
      }
      futureItems.add(item);
    }
    if (futureItems.isEmpty && _approved == null) {
      throw const PlannerSaveException(
        'Thêm ít nhất một hoạt động trước khi duyệt lịch.',
      );
    }

    final plan = await widget.repository.approve(
      week: calendar.week,
      expectedVersion: _approved?.version,
      items: futureItems,
    );
    if (!mounted) return;
    setState(() {
      _approved = plan;
      _draft = null;
      _notices = const [];
      _message = 'Đã duyệt lịch tuần.';
    });
    await widget.onPlanChanged?.call();
  });

  Future<void> _record(PlanItem item, PlanItemStatus outcome) => _run(() async {
    final plan = await widget.repository.recordOutcome(
      week: _week,
      expectedVersion: _approved!.version,
      itemId: item.id,
      outcome: outcome,
    );
    if (!mounted) return;
    setState(() => _approved = plan);
    await widget.onPlanChanged?.call();
  });

  Future<void> _edit([PlanItem? item]) async {
    final now = widget.now();
    final date =
        item == null && !_week.dayInterval(_selectedDay).end.isAfter(now)
        ? _week.day(_dayOffset(_week, now))
        : _week.day(_selectedDay);
    final value = await showDialog<PlanItem>(
      context: context,
      useRootNavigator: false,
      builder: (context) => PlanItemEditor(
        calendar: _calendar!,
        day: date,
        items: _items,
        now: widget.now,
        item: item,
      ),
    );
    if (!mounted || value == null) return;
    _replaceItem(value);
    setState(() => _selectedDay = _dayOffset(_week, value.startsAt));
  }

  void _replaceItem(PlanItem value) {
    setState(
      () => _draft = [
        for (final item in _items)
          if (item.id != value.id) item,
        value,
      ]..sort((a, b) => a.startsAt.compareTo(b.startsAt)),
    );
  }

  bool _editable(PlanItem item) =>
      !item.recorded &&
      (item.status == PlanItemStatus.draft || !item.hasStarted(widget.now()));

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        icon: const AppIconBadge(
          icon: Icons.undo_rounded,
          color: AppColors.warning,
          background: AppColors.warningSoft,
          size: 46,
          iconSize: 24,
        ),
        title: const Text('Bỏ bản nháp?'),
        content: const Text('Các chỉnh sửa chưa duyệt sẽ bị bỏ.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Tiếp tục sửa'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Bỏ bản nháp'),
          ),
        ],
      ),
    );
    if (!mounted || discard != true) return false;
    setState(() {
      _draft = null;
      _notices = const [];
      _message = null;
    });
    return true;
  }

  Future<void> _changeWeek(int offset) async {
    if (_draft != null && !await _confirmDiscard()) return;
    if (mounted) await _load(_week.day(offset));
  }

  Future<void> _reload() async {
    if (_draft != null && !await _confirmDiscard()) return;
    if (mounted) await _load(_week.monday);
  }

  Future<void> _openJournal(PlanItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => widget.journalPageBuilder(item)),
    );
    if (mounted && _draft == null) await _load(_week.monday);
  }

  @override
  Widget build(BuildContext context) {
    final calendar = _calendar;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch tuần'),
        actions: [
          IconButton(
            tooltip: 'Mở hồ sơ',
            onPressed: _busy ? null : _openProfile,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: calendar == null
            ? Center(
                child: _busy
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: AppSurfaceCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIconBadge(
                                  icon: Icons.calendar_today_outlined,
                                  color: AppColors.danger,
                                  background: AppColors.dangerSoft,
                                  size: 48,
                                  iconSize: 24,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _message ?? 'Chưa tải được lịch tuần.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: _load,
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= AppBreakpoints.wide;
                  final hPad = AppBreakpoints.horizontalPadding(
                    constraints.maxWidth,
                  );

                  final timelinePart = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _dayPicker(),
                      const SizedBox(height: 12),
                      _timeline(calendar),
                    ],
                  );

                  final summaryPart = _weeklySummary(context);

                  return ListView(
                    padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: SmoothEntrance(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_busy) ...[
                                  const ClipRRect(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(AppRadii.pill),
                                    ),
                                    child: LinearProgressIndicator(
                                      minHeight: 4,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                _weekHeader(context),
                                if (_usesManualPlanning) ...[
                                  const SizedBox(height: 12),
                                  const AppNoticeBanner(
                                    message:
                                        'Hồ sơ của bạn đang dùng lịch thủ công. Chọn Thêm hoạt động để tự sắp lịch.',
                                    tone: AppBannerTone.info,
                                  ),
                                ],
                                const SizedBox(height: 12),
                                _actions(),
                                if (_message case final message?) ...[
                                  const SizedBox(height: 12),
                                  AppNoticeBanner(
                                    message: message,
                                    tone: message.startsWith('Đã ')
                                        ? AppBannerTone.success
                                        : AppBannerTone.warning,
                                    liveRegion: true,
                                  ),
                                ],
                                if (_notices.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  for (final notice in _notices)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: AppNoticeBanner(
                                        message: notice,
                                        tone: AppBannerTone.info,
                                      ),
                                    ),
                                  if (_draft == null && _items.isEmpty)
                                    Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: TextButton.icon(
                                        onPressed: _busy ? null : _openProfile,
                                        icon: const Icon(Icons.person_outline),
                                        label: const Text('Xem lại hồ sơ'),
                                      ),
                                    ),
                                ],
                                const SizedBox(height: 14),
                                if (isWide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(flex: 7, child: timelinePart),
                                      const SizedBox(width: 18),
                                      Expanded(flex: 4, child: summaryPart),
                                    ],
                                  )
                                else ...[
                                  timelinePart,
                                  const SizedBox(height: 16),
                                  summaryPart,
                                ],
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
  }

  Widget _weekHeader(BuildContext context) => AppHeroBanner(
    gradient: AppGradients.plannerHero,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    radius: AppRadii.lg,
    child: Row(
      children: [
        IconButton(
          tooltip: 'Tuần trước',
          color: Colors.white,
          disabledColor: Colors.white38,
          onPressed: _busy ? null : () => _changeWeek(-7),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: SmoothSwitcher(
            duration: AppMotion.fast,
            child: Column(
              key: ValueKey(_week.key),
              children: [
                Text(
                  '${_week.key} – ${calendarDateKey(_week.day(6))}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _draft != null
                      ? 'Bản nháp'
                      : _approved != null
                      ? 'Đã duyệt'
                      : 'Chưa có lịch',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Tuần sau',
          color: Colors.white,
          disabledColor: Colors.white38,
          onPressed: _busy ? null : () => _changeWeek(7),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    ),
  );

  Widget _actions() => AppSurfaceCard(
    padding: const EdgeInsets.all(12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_weekHasTimeLeft) ...[
          if (_draft == null && _approved != null)
            FilledButton.tonalIcon(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _draft = _items.toList();
                      _notices = const [];
                      _message = null;
                    }),
              icon: const Icon(Icons.edit_calendar_outlined, size: 17),
              label: const Text('Chỉnh lịch'),
            )
          else if (!_usesManualPlanning)
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _generate,
              icon: const Icon(Icons.auto_awesome_outlined, size: 17),
              label: Text(_draft == null ? 'Tạo lịch nháp' : 'Tạo lại gợi ý'),
            ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _edit(),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Thêm hoạt động'),
          ),
        ],
        if (_draft == null || _needsReload)
          TextButton.icon(
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(_needsReload ? 'Tải lịch mới' : 'Tải lại'),
          ),
        if (_draft != null) ...[
          FilledButton.icon(
            onPressed:
                _busy || _needsReload || (_items.isEmpty && _approved == null)
                ? null
                : _approve,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
            label: const Text('Duyệt lịch'),
          ),
          TextButton(
            onPressed: _busy ? null : _confirmDiscard,
            child: const Text('Hủy bản nháp'),
          ),
        ],
      ],
    ),
  );

  Widget _dayPicker() {
    const days = [
      'Thứ 2',
      'Thứ 3',
      'Thứ 4',
      'Thứ 5',
      'Thứ 6',
      'Thứ 7',
      'Chủ nhật',
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (var offset = 0; offset < 7; offset++)
          ChoiceChip(
            selected: _selectedDay == offset,
            label: Text(
              '${days[offset]} · ${_week.day(offset).day}/${_week.day(offset).month}',
            ),
            onSelected: _busy
                ? null
                : (_) => setState(() => _selectedDay = offset),
          ),
      ],
    );
  }

  String _timeRange(PlanInterval interval, PlanInterval day) {
    final start = _week.local(interval.start);
    final end = _week.local(interval.end);
    final startLabel = interval.start.isBefore(day.start)
        ? '00:00'
        : clockLabel(start.hour * 60 + start.minute);
    final endLabel = !interval.end.isBefore(day.end)
        ? '24:00'
        : clockLabel(end.hour * 60 + end.minute);
    return '$startLabel – $endLabel';
  }

  static (IconData icon, Color color, Color bg) _styleForKind(
    PlanItemKind kind,
  ) {
    return switch (kind) {
      PlanItemKind.exercise => (
        Icons.directions_run_rounded,
        AppColors.featureActivity,
        AppColors.featureActivitySoft,
      ),
      PlanItemKind.meal => (
        Icons.restaurant_menu_rounded,
        AppColors.featureNutrition,
        AppColors.featureNutritionSoft,
      ),
      PlanItemKind.sleep => (
        Icons.bedtime_outlined,
        AppColors.featureSleep,
        AppColors.featureSleepSoft,
      ),
      PlanItemKind.habit => (
        Icons.check_circle_outline_rounded,
        AppColors.featureHabits,
        AppColors.featureHabitsSoft,
      ),
      PlanItemKind.manual => (
        Icons.event_note_rounded,
        AppColors.featurePlanner,
        AppColors.featurePlannerSoft,
      ),
    };
  }

  Widget _timeline(PlannerCalendar calendar) {
    final day = _week.dayInterval(_selectedDay);
    final rows = <({DateTime start, Widget widget})>[
      for (final reservation in calendar.reservations)
        if (intervalsOverlap(reservation.interval, day))
          (
            start: reservation.interval.start,
            widget: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppSurfaceCard(
                color: AppColors.surfaceSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const AppIconBadge(
                      icon: Icons.event_busy_outlined,
                      color: AppColors.textSecondary,
                      background: AppColors.surface,
                      size: 36,
                      iconSize: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reservation.title,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            _timeRange(reservation.interval, day),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      for (final item in _items)
        if (intervalsOverlap(item.interval, day))
          (start: item.startsAt, widget: _itemTile(item, day)),
    ]..sort((a, b) => a.start.compareTo(b.start));

    final outside = _items.where(
      (item) => !intervalsOverlap(item.interval, _week.interval),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_draft != null) ...[
          const AppNoticeBanner(
            tone: AppBannerTone.warning,
            icon: Icons.edit_note_rounded,
            message: 'Bản nháp · Chỉ lịch đã duyệt được dùng để nhắc.',
          ),
          const SizedBox(height: 10),
        ],
        if (rows.isEmpty)
          AppEmptyState(
            icon: Icons.event_available_outlined,
            title: 'Ngày này chưa có mục nào.',
            description: !_weekHasTimeLeft
                ? 'Chọn tuần sau để lên lịch mới.'
                : _usesManualPlanning
                ? 'Chọn Thêm hoạt động để tự sắp lịch cho ngày này.'
                : _items.isEmpty
                ? 'Tạo lịch nháp từ hồ sơ hoặc tự thêm hoạt động.'
                : 'Chọn ngày khác để xem các mục đã xếp trong tuần.',
            color: AppColors.featurePlanner,
            background: AppColors.featurePlannerSoft,
          ),
        for (final row in rows) row.widget,
        if (outside.isNotEmpty) ...[
          const SizedBox(height: 12),
          const AppSectionHeader(
            icon: Icons.schedule_rounded,
            title: 'Mục ngoài tuần theo múi giờ hiện tại',
            color: AppColors.textSecondary,
            background: AppColors.surfaceSoft,
          ),
          const SizedBox(height: 8),
          for (final item in outside) _itemTile(item, null),
        ],
      ],
    );
  }

  Widget _itemTile(PlanItem item, PlanInterval? day) {
    String dateTimeLabel(DateTime instant) {
      final local = _week.local(instant);
      return '${calendarDateKey(local)} ${clockLabel(local.hour * 60 + local.minute)}';
    }

    final timeRange = day == null
        ? '${dateTimeLabel(item.startsAt)} – ${dateTimeLabel(item.endsAt)}'
        : _timeRange(item.interval, day);
    final status = switch (item.status) {
      PlanItemStatus.completed => 'Hoàn thành',
      PlanItemStatus.skipped => 'Bỏ qua',
      _ when _draft != null && _editable(item) => 'Bản nháp',
      _ when item.hasStarted(widget.now()) => 'Chưa ghi nhận',
      _ => 'Đã duyệt',
    };
    final warning = _editable(item)
        ? _calendar!.conflictFor(item, _items)
        : null;
    final (kindIcon, kindColor, kindBg) = _styleForKind(item.kind);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(14),
        borderColor: warning != null
            ? AppColors.danger.withValues(alpha: 0.45)
            : AppColors.border,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 46,
              margin: const EdgeInsets.only(top: 2, right: 12),
              decoration: BoxDecoration(
                color: kindColor,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIconBadge(
                        icon: kindIcon,
                        color: kindColor,
                        background: kindBg,
                        size: 36,
                        iconSize: 18,
                        radius: 10,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$timeRange · ${item.kind.label} · $status${item.isLocked ? ' · Đã khóa' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (item.reason != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      item.reason!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (warning != null) ...[
                    const SizedBox(height: 8),
                    AppNoticeBanner(
                      message: warning,
                      tone: AppBannerTone.danger,
                    ),
                  ],
                  if (_draft != null && _editable(item)) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () =>
                                    _replaceItem(item.withLock(!item.isLocked)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.isLocked
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_outline_rounded,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(item.isLocked ? 'Mở khóa' : 'Khóa mục'),
                            ],
                          ),
                        ),
                        if (!item.isLocked) ...[
                          TextButton(
                            onPressed: _busy ? null : () => _edit(item),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.schedule_rounded, size: 15),
                                SizedBox(width: 4),
                                Text('Đổi giờ'),
                              ],
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            onPressed: _busy
                                ? null
                                : () => setState(
                                    () => _draft = _items
                                        .where((other) => item.id != other.id)
                                        .toList(),
                                  ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 15),
                                SizedBox(width: 4),
                                Text('Bỏ mục'),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                  if (_draft == null &&
                      item.status == PlanItemStatus.approved &&
                      item.hasStarted(widget.now())) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TextButton(
                          onPressed: _busy ? null : () => _openJournal(item),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.edit_note_rounded, size: 16),
                              SizedBox(width: 4),
                              Text('Ghi nhật ký'),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.success,
                          ),
                          onPressed: _busy
                              ? null
                              : () => _record(item, PlanItemStatus.completed),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text('Hoàn thành'),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.warning,
                          ),
                          onPressed: _busy
                              ? null
                              : () => _record(item, PlanItemStatus.skipped),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.pause_circle_outline_rounded,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text('Bỏ qua'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weeklySummary(BuildContext context) {
    final plan = _approved;
    final items = plan?.items ?? const <PlanItem>[];
    final completed = items
        .where((item) => item.status == PlanItemStatus.completed)
        .length;
    final skipped = items
        .where((item) => item.status == PlanItemStatus.skipped)
        .length;
    final upcoming = plan?.upcomingReminderItems(widget.now()).length ?? 0;
    final unrecorded = items.length - completed - skipped - upcoming;
    final ratio = items.isEmpty ? 0.0 : completed / items.length;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featurePlanner.withValues(alpha: 0.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppSectionHeader(
                  icon: Icons.insights_rounded,
                  title: 'Tổng kết tuần',
                  color: AppColors.featurePlanner,
                  background: AppColors.featurePlannerSoft,
                ),
              ),
              if (plan != null)
                AnimatedRingGauge(
                  value: ratio,
                  size: 44,
                  strokeWidth: 4.5,
                  color: AppColors.featurePlanner,
                  trackColor: AppColors.featurePlannerSoft,
                  center: Text(
                    '${(ratio * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.featurePlanner,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (plan == null)
            Text(
              'Chưa có lịch đã duyệt.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else ...[
            AnimatedProgressBar(
              value: ratio,
              height: 7,
              valueColor: AppColors.featurePlanner,
              trackColor: AppColors.featurePlannerSoft,
            ),
            const SizedBox(height: 10),
            Text(
              'Hoàn thành $completed/${items.length} · Bỏ qua $skipped',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Chưa ghi nhận $unrecorded · Sắp tới $upcoming',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
