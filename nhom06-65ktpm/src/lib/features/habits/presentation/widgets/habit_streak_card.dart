import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/streak_info.dart';

/// Thẻ tổng quan chuỗi kỷ luật (Streak) và số liệu thống kê của thói quen.
class HabitStreakCard extends StatelessWidget {
  final StreakInfo streakInfo;

  const HabitStreakCard({super.key, required this.streakInfo});

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            icon: Icons.local_fire_department_rounded,
            title: 'Chuỗi kỷ luật (Streak)',
            color: AppColors.streakAccent,
            background: AppColors.streakSoft,
            trailing: AppStatusPill(
              label: '${streakInfo.currentStreak} ngày',
              icon: Icons.local_fire_department_rounded,
              color: AppColors.streakAccent,
              background: AppColors.streakSoft,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Kỷ lục dài nhất',
                  value: '${streakInfo.longestStreak} ngày',
                  icon: Icons.emoji_events_outlined,
                  iconColor: AppColors.warning,
                  iconBg: AppColors.warningSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Tỷ lệ hoàn thành',
                  value: '${streakInfo.completionPercentage}%',
                  icon: Icons.pie_chart_outline_rounded,
                  iconColor: AppColors.primary,
                  iconBg: AppColors.primarySoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Đã hoàn thành',
                  value: '${streakInfo.totalCompletions} lần',
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: AppColors.success,
                  iconBg: AppColors.successSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Bỏ qua có lý do',
                  value: '${streakInfo.totalSkipped} lần',
                  icon: Icons.pause_circle_outline_rounded,
                  iconColor: AppColors.warning,
                  iconBg: AppColors.warningSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          AppIconBadge(
            icon: icon,
            color: iconColor,
            background: iconBg,
            size: 34,
            iconSize: 18,
            radius: 10,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
