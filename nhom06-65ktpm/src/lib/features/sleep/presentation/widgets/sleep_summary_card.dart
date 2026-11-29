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
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featureSleep.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hàng 1: Hero banner khoảng ngủ mong muốn màu chàm tím dịu hiện đại
          AppHeroBanner(
            gradient: AppGradients.sleepHero,
            padding: const EdgeInsets.all(14),
            radius: AppRadii.md,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.bedtime_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Khoảng ngủ mong muốn',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (sleepWindow != null) ...[
                        Text(
                          '${sleepWindow!.formattedRange} (${sleepWindow!.formattedDuration})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (sleepWindow!.label != null &&
                            sleepWindow!.label!.isNotEmpty)
                          Text(
                            sleepWindow!.label!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                      ] else
                        Text(
                          'Chưa đặt khung giờ cố định — bạn tự do chọn kể cả ca đêm.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12.5,
                          ),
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
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    onPressed: onEditSleepWindow,
                    icon: const Icon(Icons.tune_rounded, size: 15),
                    label: Text(
                      sleepWindow == null ? 'Thiết lập' : 'Đổi khung',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Hàng 2: 3 chỉ số tổng hợp 7 ngày
          Row(
            children: [
              const Icon(
                Icons.auto_graph_rounded,
                size: 18,
                color: AppColors.featureSleep,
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
          const SizedBox(height: 10),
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
          const SizedBox(height: 14),

          // Hàng 3: Biểu đồ cột 7 ngày với gradient chàm-tím & RepaintBoundary
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
              decoration: BoxDecoration(
                color: AppColors.featureSleepSoft.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: AppColors.featureSleep.withValues(alpha: 0.14),
                ),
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
                                  ? AppColors.featureSleep
                                  : AppColors.textMuted,
                              fontWeight: day.hasData
                                  ? FontWeight.w700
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
                              gradient: day.hasData
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF7B6FF0),
                                        Color(0xFF4B43B8),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    )
                                  : null,
                              color: day.hasData ? null : AppColors.border,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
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
