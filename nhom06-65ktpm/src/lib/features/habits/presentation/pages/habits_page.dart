import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_log.dart';
import '../../domain/entities/streak_info.dart';
import '../../domain/repositories/habit_repository.dart';
import '../controllers/habit_controller.dart';
import '../widgets/habit_card.dart';
import 'habit_detail_page.dart';
import 'habit_form_page.dart';

/// Màn hình chính quản lý thói quen, check-in hằng ngày và theo dõi streak của HealthyLife.
class HabitsPage extends StatefulWidget {
  final HabitRepository repository;
  final String currentUserId;

  const HabitsPage({
    super.key,
    required this.repository,
    this.currentUserId = 'demo-user-duc-2351170585',
  });

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  late HabitController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HabitController(
      repository: widget.repository,
      currentUserId: widget.currentUserId,
    );
    _controller.loadHabits();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Thói quen & Kỷ luật'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Tải lại dữ liệu',
                onPressed: _controller.loadHabits,
              ),
            ],
          ),
          body: SafeArea(
            child: _controller.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _controller.loadHabits,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide =
                            constraints.maxWidth >= AppBreakpoints.wide;
                        final hPad = AppBreakpoints.horizontalPadding(
                          constraints.maxWidth,
                        );
                        final habits = _controller.filteredHabits;

                        return ListView(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 92),
                          children: [
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1100,
                                ),
                                child: SmoothEntrance(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // 1. Thẻ tóm tắt tiến độ ngày hôm nay
                                      _buildDailySummaryCard(theme),
                                      const SizedBox(height: 14),

                                      // 2. Thanh chuyển ngày + bộ lọc responsive
                                      if (isWide)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildDateSelector(),
                                            ),
                                            const SizedBox(width: 12),
                                            _buildFilterChips(),
                                          ],
                                        )
                                      else ...[
                                        _buildDateSelector(),
                                        const SizedBox(height: 8),
                                        _buildFilterChips(),
                                      ],
                                      const SizedBox(height: 12),

                                      // 3. Thông báo lỗi (nếu có)
                                      if (_controller.errorMessage != null) ...[
                                        AppNoticeBanner(
                                          message: _controller.errorMessage!,
                                          tone: AppBannerTone.danger,
                                          liveRegion: true,
                                        ),
                                        const SizedBox(height: 12),
                                      ],

                                      // 4. Danh sách thói quen
                                      if (habits.isEmpty)
                                        _buildEmptyState()
                                      else if (isWide)
                                        _buildHabitsGrid(habits)
                                      else
                                        Column(
                                          children: habits
                                              .map(_buildHabitCard)
                                              .toList(),
                                        ),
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
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openCreateHabit,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Thêm thói quen'),
          ),
        );
      },
    );
  }

  Widget _buildHabitsGrid(List<Habit> habits) {
    final rows = <Widget>[];
    for (var i = 0; i < habits.length; i += 2) {
      final left = habits[i];
      final right = i + 1 < habits.length ? habits[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildHabitCard(left)),
              const SizedBox(width: 12),
              Expanded(
                child: right != null
                    ? _buildHabitCard(right)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildHabitCard(Habit habit) {
    final dayStatus = _controller.getDayStatusForHabit(habit);
    final currentLog = _controller.selectedDateLogs[habit.id];
    final streakInfo = _controller.streakInfos[habit.id] ?? const StreakInfo();

    return HabitCard(
      habit: habit,
      dayStatus: dayStatus,
      currentLog: currentLog,
      streakInfo: streakInfo,
      onTap: () => _openHabitDetail(habit),
      onComplete: () => _controller.checkInHabit(
        habitId: habit.id,
        status: CheckInStatus.completed,
      ),
      onSkip: (reason) => _controller.checkInHabit(
        habitId: habit.id,
        status: CheckInStatus.skipped,
        reason: reason,
      ),
      onUndo: () => _controller.undoCheckIn(habit.id),
      onEdit: () => _openEditHabit(habit),
      onToggleActive: () => _controller.toggleActive(habit.id),
      onDelete: () => _controller.deleteHabit(habit.id),
    );
  }

  Widget _buildDailySummaryCard(ThemeData theme) {
    final completed = _controller.completedCountForSelectedDate;
    final due = _controller.dueCountForSelectedDate;
    final ratio = _controller.progressRatioForSelectedDate;
    final percent = (ratio * 100).toInt();

    final isToday = DateHelper.isSameDay(
      _controller.selectedDate,
      DateTime.now(),
    );
    final dateLabel = isToday
        ? 'Hôm nay, ${DateHelper.formatVietnameseDate(_controller.selectedDate)}'
        : DateHelper.formatVietnameseDate(_controller.selectedDate);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryMuted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.track_changes_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  dateLabel,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SmoothSwitcher(
            duration: AppMotion.fast,
            child: Align(
              key: ValueKey('$completed-$due'),
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                due == 0
                    ? 'Không có thói quen nào đến hạn'
                    : completed == due
                        ? 'Xuất sắc! Hoàn thành 100% mục tiêu'
                        : 'Đã hoàn thành $completed trên $due thói quen',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  height: 1.25,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedProgressBar(
            value: ratio,
            height: 8,
            trackColor: Colors.white.withValues(alpha: 0.22),
            valueColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    final now = DateTime.now();
    final yesterday = DateHelper.shiftDays(now, -1);
    final tomorrow = DateHelper.shiftDays(now, 1);

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _dateChip('Hôm qua', yesterday),
                const SizedBox(width: 8),
                _dateChip('Hôm nay', now),
                const SizedBox(width: 8),
                _dateChip('Ngày mai', tomorrow),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _controller.selectedDate,
                firstDate: DateTime(2025),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                _controller.setSelectedDate(picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Tooltip(
                message: 'Chọn ngày bất kỳ',
                child: Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateChip(String label, DateTime date) {
    final isSelected = DateHelper.isSameDay(_controller.selectedDate, date);
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) _controller.setSelectedDate(date);
      },
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            avatar: const Icon(Icons.play_circle_outline_rounded, size: 16),
            label: const Text('Đang theo dõi'),
            selected: _controller.filter == 'active',
            onSelected: (_) => _controller.setFilter('active'),
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.list_alt_rounded, size: 16),
            label: const Text('Tất cả'),
            selected: _controller.filter == 'all',
            onSelected: (_) => _controller.setFilter('all'),
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.pause_circle_outline_rounded, size: 16),
            label: const Text('Tạm dừng'),
            selected: _controller.filter == 'paused',
            onSelected: (_) => _controller.setFilter('paused'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const AppEmptyState(
      icon: Icons.checklist_rtl_rounded,
      title: 'Chưa có thói quen nào trong danh mục này',
      description:
          'Hãy nhấn nút "Thêm thói quen" bên dưới để bắt đầu xây dựng lối sống kỷ luật và lành mạnh!',
      color: AppColors.featureHabits,
      background: AppColors.featureHabitsSoft,
    );
  }

  Future<void> _openCreateHabit() async {
    final newHabit = await Navigator.of(context).push<Habit>(
      MaterialPageRoute(
        builder: (ctx) => HabitFormPage(ownerUid: widget.currentUserId),
      ),
    );

    if (newHabit != null) {
      await _controller.createHabit(newHabit);
    }
  }

  Future<void> _openEditHabit(Habit habit) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (ctx) =>
            HabitFormPage(habit: habit, ownerUid: widget.currentUserId),
      ),
    );

    if (result is Habit) {
      await _controller.updateHabit(result);
    } else if (result == 'delete') {
      await _controller.deleteHabit(habit.id);
    }
  }

  void _openHabitDetail(Habit habit) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (ctx) => HabitDetailPage(
              habit: habit,
              repository: widget.repository,
              currentUserId: widget.currentUserId,
            ),
          ),
        )
        .then((_) => _controller.loadHabits());
  }
}
