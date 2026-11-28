import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_log.dart';
import '../../domain/entities/streak_info.dart';
import '../../domain/repositories/habit_repository.dart';
import '../widgets/habit_streak_card.dart';
import '../widgets/habit_week_calendar.dart';
import 'habit_form_page.dart';

/// Màn hình chi tiết thói quen, biểu đồ lịch sử tuần và thống kê chuỗi kỷ luật (Streak).
class HabitDetailPage extends StatefulWidget {
  final Habit habit;
  final HabitRepository repository;
  final String currentUserId;

  const HabitDetailPage({
    super.key,
    required this.habit,
    required this.repository,
    required this.currentUserId,
  });

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  late Habit _habit;
  List<HabitLog> _logs = [];
  StreakInfo _streakInfo = const StreakInfo();
  DateTime _selectedDate = DateHelper.normalize(DateTime.now());
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _habit = widget.habit;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final logs = await widget.repository.getHabitLogs(_habit.id);
      final streak = await widget.repository.getStreakInfo(
        _habit,
        referenceDate: _selectedDate,
      );
      setState(() {
        _logs = logs;
        _streakInfo = streak;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_habit.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Chỉnh sửa thói quen',
            onPressed: _editHabit,
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= AppBreakpoints.wide;
                    final hPad = AppBreakpoints.horizontalPadding(
                      constraints.maxWidth,
                    );

                    final overviewColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildInfoCard(theme),
                        const SizedBox(height: 14),
                        HabitStreakCard(streakInfo: _streakInfo),
                        const SizedBox(height: 14),
                        HabitWeekCalendar(
                          habit: _habit,
                          logs: _logs,
                          selectedDate: _selectedDate,
                          onDateSelected: (date) {
                            setState(() => _selectedDate = date);
                          },
                        ),
                      ],
                    );

                    final historyColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSectionHeader(
                          icon: Icons.history_rounded,
                          title: 'Nhật ký check-in gần đây',
                          color: AppColors.featureHabits,
                          background: AppColors.featureHabitsSoft,
                          trailing: AppStatusPill(
                            label: '${_logs.length} lượt ghi',
                            color: AppColors.textSecondary,
                            background: AppColors.surfaceSoft,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_logs.isEmpty)
                          const AppEmptyState(
                            icon: Icons.fact_check_outlined,
                            title: 'Chưa có lượt check-in nào được ghi nhận.',
                            color: AppColors.featureHabits,
                            background: AppColors.featureHabitsSoft,
                          )
                        else
                          ..._logs.take(15).map(_buildLogTile),
                      ],
                    );

                    return ListView(
                      padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: SmoothEntrance(
                              child: isWide
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 6,
                                          child: overviewColumn,
                                        ),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          flex: 5,
                                          child: historyColumn,
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        overviewColumn,
                                        const SizedBox(height: 20),
                                        historyColumn,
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
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppStatusPill(
                label: _habit.isActive ? 'Đang theo dõi' : 'Đang tạm dừng',
                icon: _habit.isActive
                    ? Icons.play_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                color: _habit.isActive
                    ? AppColors.success
                    : AppColors.textSecondary,
                background: _habit.isActive
                    ? AppColors.successSoft
                    : AppColors.surfaceSoft,
              ),
              AppStatusPill(
                label: 'Chu kỳ: ${_habit.frequency.displayLabel}',
                icon: Icons.repeat_rounded,
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
            ],
          ),
          if (_habit.description != null && _habit.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_habit.description!, style: theme.textTheme.bodyMedium),
          ],
          if (_habit.reminderTime != null) ...[
            const SizedBox(height: 10),
            AppStatusPill(
              label: 'Nhắc lúc: ${_habit.reminderTime}',
              icon: Icons.alarm_rounded,
              color: AppColors.info,
              background: AppColors.infoSoft,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLogTile(HabitLog log) {
    final isCompleted = log.status == CheckInStatus.completed;
    final isSkipped = log.status == CheckInStatus.skipped;
    final (color, bg, icon) = isCompleted
        ? (AppColors.success, AppColors.successSoft, Icons.check_rounded)
        : isSkipped
            ? (AppColors.warning, AppColors.warningSoft, Icons.pause_rounded)
            : (AppColors.danger, AppColors.dangerSoft, Icons.close_rounded);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppSurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            AppIconBadge(
              icon: icon,
              color: color,
              background: bg,
              size: 36,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateHelper.formatVietnameseDate(log.date),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    log.reason != null
                        ? 'Lý do: ${log.reason}'
                        : (isCompleted
                              ? 'Đã hoàn thành xuất sắc'
                              : 'Không hoàn thành'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: log.reason != null
                          ? AppColors.warning
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${log.loggedAt.hour.toString().padLeft(2, '0')}:${log.loggedAt.minute.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editHabit() async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (ctx) =>
            HabitFormPage(habit: _habit, ownerUid: widget.currentUserId),
      ),
    );

    if (result is Habit) {
      await widget.repository.saveHabit(result);
      setState(() => _habit = result);
      await _loadData();
    } else if (result == 'delete') {
      await widget.repository.deleteHabit(_habit.id);
      if (mounted) Navigator.of(context).pop();
    }
  }
}
