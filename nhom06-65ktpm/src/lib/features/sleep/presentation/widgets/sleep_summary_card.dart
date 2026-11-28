import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/sleep_window.dart';
import '../../domain/logic/sleep_schedule_analyzer.dart';

/// Thẻ tổng quan giấc ngủ 7 ngày và khoảng ngủ mong muốn do người dùng tự đặt.
///
/// Ngày không có dữ liệu được hiển thị trung tính ("Chưa ghi nhận"), không đánh dấu thất bại.
class SleepSummaryCard extends StatelessWidget {
  final SleepWeeklySummary summary;
  final SleepWindow? sleepWindow;
  final VoidCallback onEditSleepWindow;

  const SleepSummaryCard({
    super.key,
    required this.summary,
    required this.sleepWindow,
    required this.onEditSleepWindow,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hàng 1: Khoảng ngủ mong muốn
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppIconBadge(
                icon: Icons.bedtime_outlined,
                color: AppColors.featureSleep,
                background: AppColors.featureSleepSoft,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Khoảng ngủ mong muốn',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 3),
                    if (sleepWindow != null) ...[
                      Text(
                        '${sleepWindow!.formattedRange} (${sleepWindow!.formattedDuration})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.featureSleep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (sleepWindow!.label != null &&
                          sleepWindow!.label!.isNotEmpty)
                        Text(
                          sleepWindow!.label!,
                          style: theme.textTheme.bodySmall,
                        ),
                    ] else
                      Text(
                        'Chưa đặt khung giờ cố định — bạn tự do chọn kể cả ca đêm.',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: sleepWindow == null
                    ? 'Đặt khoảng ngủ mong muốn'
                    : 'Chỉnh sửa khoảng ngủ mong muốn',
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onEditSleepWindow,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(sleepWindow == null ? 'Thiết lập' : 'Đổi khung'),
                ),
              ),
            ],
          ),
          const Divider(height: 26),

          // Hàng 2: 3 chỉ số tổng hợp 7 ngày
          Row(
            children: [
              const Icon(
                Icons.auto_graph_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tính đều đặn 7 ngày gần nhất',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricChip(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.featureSleep,
                iconBg: AppColors.featureSleepSoft,
                label: 'Trung bình',
                value: summary.formattedAverageDuration,
                semanticLabel:
                    'Thời lượng ngủ trung bình: ${summary.formattedAverageDuration}',
              ),
              _MetricChip(
                icon: Icons.wb_sunny_outlined,
                iconColor: AppColors.warning,
                iconBg: AppColors.warningSoft,
                label: 'Tỉnh táo tự đánh giá',
                value: summary.averageAlertnessScore == null
                    ? 'Chưa có'
                    : '${summary.averageAlertnessScore!.toStringAsFixed(1)} / 5',
                semanticLabel: summary.averageAlertnessScore == null
                    ? 'Mức tỉnh táo trung bình: chưa có dữ liệu'
                    : 'Mức tỉnh táo trung bình ${summary.averageAlertnessScore!.toStringAsFixed(1)} trên 5',
              ),
              _MetricChip(
                icon: Icons.insights_rounded,
                iconColor: AppColors.primary,
                iconBg: AppColors.primarySoft,
                label: 'Độ đều đặn',
                value: summary.regularityScore == null
                    ? '${summary.loggedDaysCount}/7 ngày có ghi'
                    : '${summary.regularityScore}% (${summary.loggedDaysCount}/7 ngày)',
                semanticLabel: summary.regularityScore == null
                    ? 'Đã ghi nhận ${summary.loggedDaysCount} trên 7 ngày'
                    : 'Độ đều đặn ${summary.regularityScore} phần trăm, ${summary.loggedDaysCount} trên 7 ngày có ghi nhận',
              ),
            ],
          ),
          if (summary.averageBedtimeDeviationMinutes != null) ...[
            const SizedBox(height: 10),
            Text(
              'Độ lệch giờ đi ngủ trung bình so với khoảng mong muốn: '
              '${summary.averageBedtimeDeviationMinutes} phút.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),

          // Hàng 3: Biểu đồ cột 7 ngày với animation mượt
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: summary.days.map((day) {
                final dayLabel = DateHelper.weekdayToVietnamese(
                  day.date.weekday,
                  short: true,
                );
                final hours = day.totalMinutes / 60.0;
                final barHeight = day.hasData
                    ? (hours.clamp(1.0, 12.0) / 12.0 * 56.0)
                    : 8.0;
                final semanticDesc = day.hasData
                    ? '$dayLabel: đã ghi nhận ${hours.toStringAsFixed(1)} giờ ngủ'
                    : '$dayLabel: chưa ghi nhận giấc ngủ';

                return Expanded(
                  child: Semantics(
                    label: semanticDesc,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          day.hasData ? '${hours.toStringAsFixed(1)}h' : '—',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: day.hasData
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                            fontWeight: day.hasData
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 6),
                        AnimatedContainer(
                          duration: AppMotion.slow,
                          curve: AppMotion.standard,
                          width: 20,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: day.hasData
                                ? AppColors.featureSleep
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          dayLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ký hiệu "—" là ngày chưa ghi nhận dữ liệu (không tính là thất bại).',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final String semanticLabel;

  const _MetricChip({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: icon,
              color: iconColor,
              background: iconBg,
              size: 30,
              iconSize: 16,
              radius: 9,
            ),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: theme.textTheme.labelSmall),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
