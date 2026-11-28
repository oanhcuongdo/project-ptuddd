import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_log.dart';
import '../../domain/logic/streak_calculator.dart';

/// Thanh lịch tuần (7 ngày) hiển thị trực quan trạng thái thói quen.
class HabitWeekCalendar extends StatelessWidget {
  final Habit habit;
  final List<HabitLog> logs;
  final DateTime selectedDate;
  final ValueChanged<DateTime>? onDateSelected;

  const HabitWeekCalendar({
    super.key,
    required this.habit,
    required this.logs,
    required this.selectedDate,
    this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final weekItems = StreakCalculator.getWeekStatus(
      habit,
      logs,
      selectedDate,
      referenceDate: DateHelper.normalize(DateTime.now()),
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.date_range_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Lịch sử tuần này',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _legendItem(AppColors.success, 'Đạt'),
                  _legendItem(AppColors.warning, 'Bỏ qua'),
                  _legendItem(AppColors.danger, 'Lỡ'),
                  _legendItem(AppColors.textMuted, 'Nghỉ/Chờ'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: weekItems.map((item) {
              final isSelected = DateHelper.isSameDay(item.date, selectedDate);
              final isToday = DateHelper.isSameDay(item.date, DateTime.now());

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    onTap: onDateSelected != null
                        ? () => onDateSelected!(item.date)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: AppMotion.fast,
                      curve: AppMotion.standard,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: isToday
                            ? Border.all(
                                color: AppColors.primary.withValues(alpha: 0.7),
                                width: 1.4,
                              )
                            : Border.all(color: Colors.transparent, width: 1.4),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateHelper.weekdayToVietnamese(
                              item.date.weekday,
                              short: true,
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.date.day}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isToday || isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _statusIndicator(item.status),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _statusIndicator(HabitDayStatus status) {
    final (bg, fg, icon) = switch (status) {
      HabitDayStatus.completed => (
        AppColors.success,
        Colors.white,
        Icons.check_rounded,
      ),
      HabitDayStatus.skipped => (
        AppColors.warning,
        Colors.white,
        Icons.pause_rounded,
      ),
      HabitDayStatus.missed => (
        AppColors.danger,
        Colors.white,
        Icons.close_rounded,
      ),
      HabitDayStatus.pending => (
        AppColors.surfaceMuted,
        AppColors.textSecondary,
        Icons.hourglass_empty_rounded,
      ),
      HabitDayStatus.future => (
        AppColors.surfaceSoft,
        AppColors.textMuted,
        Icons.schedule_rounded,
      ),
      HabitDayStatus.restDay => (
        AppColors.surfaceSoft,
        AppColors.textMuted,
        null,
      ),
    };

    return AnimatedContainer(
      duration: AppMotion.fast,
      width: 22,
      height: 22,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: icon != null ? Icon(icon, size: 13, color: fg) : null,
    );
  }
}
