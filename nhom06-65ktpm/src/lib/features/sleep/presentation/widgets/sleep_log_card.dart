import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/sleep_log.dart';

/// Thẻ hiển thị một bản ghi nhật ký giấc ngủ tự khai báo.
class SleepLogCard extends StatelessWidget {
  final SleepLog log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SleepLogCard({
    super.key,
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = log.sleptAt.toLocal();
    final end = log.wokeAt.toLocal();

    final startClock = _formatClock(start);
    final endClock = _formatClock(end);
    final startDateLabel = DateHelper.formatVietnameseDate(start);
    final endDateSuffix = log.crossesMidnight
        ? ' (+1 ngày, ${end.day.toString().padLeft(2, '0')}/${end.month.toString().padLeft(2, '0')})'
        : '';

    final semanticDescription =
        'Nhật ký ngủ ngày $startDateLabel, từ $startClock đến $endClock$endDateSuffix, '
        'thời lượng ${log.formattedDuration}, mức tỉnh táo ${log.alertness.label}.';

    return Semantics(
      container: true,
      label: semanticDescription,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconBadge(
                    icon: log.isDaytimeSleep
                        ? Icons.wb_twilight_outlined
                        : Icons.nights_stay_outlined,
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
                          startDateLabel,
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$startClock – $endClock$endDateSuffix',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Chỉnh sửa nhật ký ngủ $startClock đến $endClock',
                    child: IconButton(
                      tooltip: 'Chỉnh sửa',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      onPressed: onEdit,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Xóa nhật ký ngủ $startClock đến $endClock',
                    child: IconButton(
                      tooltip: 'Xóa',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: AppColors.danger,
                      ),
                      onPressed: onDelete,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AppStatusPill(
                    icon: Icons.timelapse_rounded,
                    label: log.formattedDuration,
                    color: AppColors.primaryDark,
                    background: AppColors.primarySoft,
                  ),
                  AppStatusPill(
                    icon: _alertnessIcon(log.alertness),
                    label: '${log.alertness.score}/5 • ${log.alertness.label}',
                    color: AppColors.featureSleep,
                    background: AppColors.featureSleepSoft,
                  ),
                  if (log.crossesMidnight)
                    const AppStatusPill(
                      icon: Icons.nights_stay_outlined,
                      label: 'Qua nửa đêm',
                      color: AppColors.info,
                      background: AppColors.infoSoft,
                    ),
                  if (log.isDaytimeSleep)
                    const AppStatusPill(
                      icon: Icons.wb_twilight_outlined,
                      label: 'Ngủ ban ngày (ca đêm)',
                      color: AppColors.warning,
                      background: AppColors.warningSoft,
                    ),
                ],
              ),
              if (log.note != null && log.note!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(log.note!, style: theme.textTheme.bodySmall),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static IconData _alertnessIcon(AlertnessLevel level) {
    switch (level) {
      case AlertnessLevel.veryGroggy:
        return Icons.battery_1_bar_rounded;
      case AlertnessLevel.groggy:
        return Icons.battery_3_bar_rounded;
      case AlertnessLevel.neutral:
        return Icons.battery_4_bar_rounded;
      case AlertnessLevel.refreshed:
        return Icons.battery_6_bar_rounded;
      case AlertnessLevel.energized:
        return Icons.bolt_rounded;
    }
  }
}
