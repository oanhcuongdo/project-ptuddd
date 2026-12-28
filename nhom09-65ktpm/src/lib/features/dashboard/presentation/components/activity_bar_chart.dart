import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../chat/presentation/styles/chat_styles.dart';
import '../../data/models/learning_activity_model.dart';
import '../providers/dashboard_provider.dart';

/// Biểu đồ cột thời lượng học (phút) hỗ trợ chuyển nhanh 2 chế độ:
/// - `7 ngày`: T2 -> CN trong tuần
/// - `12 tháng`: T1 -> T12 của năm đang chọn
class ActivityBarChart extends StatelessWidget {
  final DashboardChartRange range;
  final ValueChanged<DashboardChartRange> onRangeChanged;
  final List<ActivityBarPoint> points;
  final int selectedYear;

  const ActivityBarChart({
    super.key,
    required this.range,
    required this.onRangeChanged,
    required this.points,
    required this.selectedYear,
  });

  @override
  Widget build(BuildContext context) {
    final maxMinutes = points.fold<int>(
      0,
      (prev, p) => p.minutes > prev ? p.minutes : prev,
    );
    final axisMax = maxMinutes <= 0
        ? 30
        : (((maxMinutes + 9) ~/ 10) * 10).clamp(10, 10000);
    final axisMid = axisMax ~/ 2;
    final totalPeriodMinutes =
        points.fold<int>(0, (sum, p) => sum + p.minutes);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ChatStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Biểu đồ thời lượng học',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    range == DashboardChartRange.week7Days
                        ? 'Tổng $totalPeriodMinutes phút trong tuần'
                        : 'Tổng $totalPeriodMinutes phút trong năm $selectedYear',
                    style: ChatStyles.metaText,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RangeTabButton(
                      label: '7 ngày',
                      active: range == DashboardChartRange.week7Days,
                      onTap: () =>
                          onRangeChanged(DashboardChartRange.week7Days),
                    ),
                    _RangeTabButton(
                      label: '12 tháng',
                      active: range == DashboardChartRange.year12Months,
                      onTap: () =>
                          onRangeChanged(DashboardChartRange.year12Months),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Khu vực biểu đồ cột + lưới trục Y
          SizedBox(
            height: 210,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Trục dọc Y
                SizedBox(
                  width: 34,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 26),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${axisMax}p',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          '${axisMid}p',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const Text(
                          '0p',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Các đường lưới ngang & các cột
                Expanded(
                  child: Stack(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 22, bottom: 26),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Divider(height: 1, color: Color(0xFFE2ECEE)),
                            Divider(height: 1, color: Color(0xFFE2ECEE)),
                            Divider(height: 1, color: Color(0xFFCBD5E1)),
                          ],
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: points.map((p) {
                          final ratio = (p.minutes / axisMax).clamp(0.0, 1.0);
                          return Expanded(
                            child: _BarColumn(
                              point: p,
                              ratio: ratio,
                              compactLabel:
                                  range == DashboardChartRange.year12Months,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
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

class _RangeTabButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RangeTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? ChatStyles.tealDark : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  final ActivityBarPoint point;
  final double ratio;
  final bool compactLabel;

  const _BarColumn({
    required this.point,
    required this.ratio,
    required this.compactLabel,
  });

  @override
  Widget build(BuildContext context) {
    const maxBarHeight = 148.0;
    final barHeight = point.minutes > 0
        ? (ratio * maxBarHeight).clamp(8.0, maxBarHeight)
        : 4.0;
    final tooltipText = point.minutes > 0
        ? '${point.tooltipLabel}\n${point.minutes} phút (${point.sessions} buổi Video Call)'
        : '${point.tooltipLabel}\nChưa có buổi học';

    final barColor = point.minutes <= 0
        ? const Color(0xFFE2E8F0)
        : (point.isHighlighted
            ? AppColors.streakOrange
            : ChatStyles.tealPrimary);

    return Tooltip(
      message: tooltipText,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: 16,
            child: point.minutes > 0
                ? Text(
                    '${point.minutes}p',
                    style: TextStyle(
                      fontSize: compactLabel ? 9.5 : 10.5,
                      fontWeight: FontWeight.w700,
                      color: point.isHighlighted
                          ? AppColors.streakOrange
                          : ChatStyles.tealDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: compactLabel ? 16 : 26,
            height: barHeight,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
                bottom: Radius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 18,
            child: Text(
              point.label,
              style: TextStyle(
                fontSize: compactLabel ? 10.5 : 11,
                fontWeight:
                    point.isHighlighted ? FontWeight.w800 : FontWeight.w600,
                color: point.isHighlighted
                    ? ChatStyles.tealDark
                    : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
