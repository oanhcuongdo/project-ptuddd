import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_log.dart';
import '../../domain/entities/streak_info.dart';
import 'skip_reason_dialog.dart';

/// Thẻ hiển thị một thói quen trên danh sách kèm trạng thái check-in trong ngày.
class HabitCard extends StatelessWidget {
  final Habit habit;
  final HabitDayStatus dayStatus;
  final HabitLog? currentLog;
  final StreakInfo streakInfo;
  final VoidCallback onTap;
  final VoidCallback onComplete;
  final ValueChanged<String?> onSkip;
  final VoidCallback onUndo;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  const HabitCard({
    super.key,
    required this.habit,
    required this.dayStatus,
    this.currentLog,
    required this.streakInfo,
    required this.onTap,
    required this.onComplete,
    required this.onSkip,
    required this.onUndo,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  Color get _statusAccent {
    if (!habit.isActive) return AppColors.textMuted;
    return switch (dayStatus) {
      HabitDayStatus.completed => AppColors.success,
      HabitDayStatus.skipped => AppColors.warning,
      HabitDayStatus.missed => AppColors.danger,
      HabitDayStatus.pending => AppColors.primary,
      HabitDayStatus.future || HabitDayStatus.restDay => AppColors.border,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = dayStatus == HabitDayStatus.completed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        color: isCompleted
            ? AppColors.successSoft.withValues(alpha: 0.35)
            : AppColors.surface,
        borderColor: isCompleted
            ? AppColors.success.withValues(alpha: 0.32)
            : AppColors.border,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              width: 4,
              height: 44,
              margin: const EdgeInsets.only(top: 2, right: 12),
              decoration: BoxDecoration(
                color: _statusAccent,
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  habit.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    decoration: !habit.isActive
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: !habit.isActive
                                        ? AppColors.textMuted
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                if (!habit.isActive)
                                  const AppStatusPill(
                                    label: 'Tạm dừng (đóng băng streak)',
                                    icon: Icons.pause_rounded,
                                    color: AppColors.textSecondary,
                                    background: AppColors.surfaceSoft,
                                  ),
                              ],
                            ),
                            if (habit.description != null &&
                                habit.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                habit.description!,
                                style: theme.textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStreakBadge(),
                      _buildMenuButton(context),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.repeat_rounded,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            habit.frequency.displayLabel,
                            style: theme.textTheme.labelSmall,
                          ),
                          if (habit.reminderTime != null) ...[
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.alarm_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              habit.reminderTime!,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                      _buildActionWidget(context),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakBadge() {
    final activeStreak = streakInfo.currentStreak > 0 && habit.isActive;
    return AnimatedContainer(
      duration: AppMotion.fast,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: activeStreak ? AppColors.streakSoft : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            !habit.isActive
                ? Icons.pause_circle_outline_rounded
                : Icons.local_fire_department_rounded,
            size: 15,
            color: activeStreak ? AppColors.streakAccent : AppColors.textMuted,
          ),
          const SizedBox(width: 3),
          Text(
            '${streakInfo.currentStreak}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: activeStreak
                  ? AppColors.streakAccent
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      icon: const Icon(
        Icons.more_vert_rounded,
        size: 20,
        color: AppColors.textMuted,
      ),
      onSelected: (val) {
        switch (val) {
          case 'edit':
            onEdit();
            break;
          case 'toggle':
            onToggleActive();
            break;
          case 'delete':
            _confirmDelete(context);
            break;
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 8),
              Text('Chỉnh sửa'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'toggle',
          child: Row(
            children: [
              Icon(
                habit.isActive
                    ? Icons.pause_circle_outline_rounded
                    : Icons.play_circle_outline_rounded,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(habit.isActive ? 'Tạm dừng' : 'Tiếp tục theo dõi'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
              SizedBox(width: 8),
              Text('Xóa thói quen', style: TextStyle(color: AppColors.danger)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionWidget(BuildContext context) {
    // 1. Ngày tương lai: Chặn ghi nhận check-in/bỏ qua, chỉ hiển thị trạng thái chưa đến hạn
    if (dayStatus == HabitDayStatus.future) {
      return const AppStatusPill(
        label: 'Chưa đến hạn',
        icon: Icons.schedule_rounded,
        color: AppColors.textSecondary,
        background: AppColors.surfaceSoft,
      );
    }

    // 2. Thói quen đang tạm dừng
    if (!habit.isActive) {
      return const AppStatusPill(
        label: 'Đang tạm dừng',
        icon: Icons.pause_rounded,
        color: AppColors.textSecondary,
        background: AppColors.surfaceSoft,
      );
    }

    switch (dayStatus) {
      case HabitDayStatus.completed:
        return InkWell(
          onTap: onUndo,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 16,
                ),
                SizedBox(width: 5),
                Text(
                  'Đã xong',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );

      case HabitDayStatus.skipped:
        return InkWell(
          onTap: onUndo,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_rounded,
                  color: AppColors.warning,
                  size: 16,
                ),
                const SizedBox(width: 5),
                Text(
                  currentLog?.reason != null ? 'Bỏ qua' : 'Đã bỏ qua',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );

      case HabitDayStatus.restDay:
        return const AppStatusPill(
          label: 'Hôm nay nghỉ',
          icon: Icons.weekend_outlined,
          color: AppColors.textSecondary,
          background: AppColors.surfaceSoft,
        );

      case HabitDayStatus.missed:
        return Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const AppStatusPill(
              label: 'Chưa làm',
              color: AppColors.danger,
              background: AppColors.dangerSoft,
            ),
            _buildCheckInButtons(context),
          ],
        );

      case HabitDayStatus.pending:
        return _buildCheckInButtons(context);

      case HabitDayStatus.future:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCheckInButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Bỏ qua có lý do',
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.pause_circle_outline_rounded,
            color: AppColors.warning,
            size: 21,
          ),
          onPressed: () async {
            final reason = await showDialog<String>(
              context: context,
              builder: (ctx) => SkipReasonDialog(habitName: habit.name),
            );
            if (reason != null) {
              onSkip(reason);
            }
          },
        ),
        FilledButton.tonalIcon(
          onPressed: onComplete,
          icon: const Icon(Icons.check_rounded, size: 16),
          label: const Text('Check-in', style: TextStyle(fontSize: 12.5)),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 34),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const AppIconBadge(
          icon: Icons.delete_outline_rounded,
          color: AppColors.danger,
          background: AppColors.dangerSoft,
          size: 46,
          iconSize: 24,
        ),
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc chắn muốn xóa thói quen "${habit.name}"? Lịch sử check-in sẽ bị xóa hoàn toàn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              onDelete();
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }
}
