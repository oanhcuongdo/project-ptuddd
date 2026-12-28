import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../../core/utils/date_helper.dart';
import '../../domain/entities/routine_block.dart';

/// Giao diện lịch sinh hoạt 24 giờ responsive cho cả Android và Web.
///
/// Hiển thị trực quan trục giờ 00:00 → 24:00 cùng các khối:
/// - Ca làm việc (hỗ trợ tách đoạn qua nửa đêm, ví dụ ca đêm 22:00–06:00).
/// - Khoảng bận cố định.
/// - Khoảng ngủ mong muốn (cả ban đêm lẫn ban ngày).
/// - Giấc ngủ đã ghi nhận (tự tách đoạn nếu qua mốc 00:00).
class ResponsiveRoutineTimeline extends StatelessWidget {
  final DateTime selectedDate;
  final List<DailyTimelineSegment> segments;
  final List<String> conflictWarnings;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onSelectToday;

  const ResponsiveRoutineTimeline({
    super.key,
    required this.selectedDate,
    required this.segments,
    this.conflictWarnings = const [],
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onSelectToday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = DateHelper.formatVietnameseDate(selectedDate);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header điều hướng ngày
          AppSectionHeader(
            icon: Icons.view_timeline_outlined,
            title: 'Lịch sinh hoạt 24 giờ',
            color: AppColors.primary,
            background: AppColors.primarySoft,
            trailing: Semantics(
              button: true,
              label: 'Chuyển về hôm nay',
              child: TextButton(
                onPressed: onSelectToday,
                child: const Text('Hôm nay'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Xem lịch ngày hôm trước',
                  child: IconButton(
                    tooltip: 'Ngày trước (Alt + ←)',
                    onPressed: onPreviousDay,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    label: 'Đang xem lịch sinh hoạt ngày $dateLabel',
                    child: SmoothSwitcher(
                      duration: AppMotion.fast,
                      child: Text(
                        dateLabel,
                        key: ValueKey(dateLabel),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Xem lịch ngày tiếp theo',
                  child: IconButton(
                    tooltip: 'Ngày sau (Alt + →)',
                    onPressed: onNextDay,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
              ],
            ),
          ),

          // Chú giải màu
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: RoutineBlockKind.values
                .map(
                  (kind) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _colorForKind(kind),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(kind.label, style: theme.textTheme.labelSmall),
                    ],
                  ),
                )
                .toList(),
          ),

          // Cảnh báo xung đột ca làm vs khoảng ngủ mong muốn
          if (conflictWarnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final warning in conflictWarnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  label: 'Cảnh báo lịch: $warning',
                  child: AppNoticeBanner(
                    message: warning,
                    tone: AppBannerTone.danger,
                    icon: Icons.warning_amber_rounded,
                  ),
                ),
              ),
          ],

          const SizedBox(height: 14),
          // Thanh trục 24 giờ trực quan
          _Day24HourBar(segments: segments),
          const SizedBox(height: 16),

          // Danh sách chi tiết các đoạn thời gian trong ngày
          if (segments.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Text(
                'Chưa có khối lịch hoặc giấc ngủ nào trong ngày này.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            )
          else
            Column(
              children: segments.map((seg) {
                final accent = _colorForKind(seg.kind);
                final semanticText =
                    '${seg.kind.label}: ${seg.title}, thời gian ${seg.formattedRange}'
                    '${seg.subtitle != null ? ', ${seg.subtitle}' : ''}';

                return Semantics(
                  container: true,
                  label: semanticText,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 4,
                          height: 38,
                          margin: const EdgeInsets.only(right: 10, top: 2),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        SizedBox(
                          width: 108,
                          child: Row(
                            children: [
                              Icon(
                                _iconForKind(seg.kind),
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  seg.formattedRange,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                seg.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (seg.subtitle != null)
                                Text(
                                  seg.subtitle!,
                                  style: theme.textTheme.bodySmall,
                                ),
                              if (seg.continuedFromPreviousDay ||
                                  seg.continuesToNextDay)
                                Text(
                                  seg.continuedFromPreviousDay
                                      ? 'Tiếp nối từ ngày hôm trước qua mốc 00:00'
                                      : 'Kéo dài sang ngày kế tiếp sau 24:00',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.featureSleep,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  static Color _colorForKind(RoutineBlockKind kind) {
    switch (kind) {
      case RoutineBlockKind.workShift:
        return AppColors.streakAccent;
      case RoutineBlockKind.busy:
        return AppColors.textSecondary;
      case RoutineBlockKind.sleepTarget:
        return AppColors.featureSleep;
      case RoutineBlockKind.sleepLogged:
        return AppColors.primary;
    }
  }

  static IconData _iconForKind(RoutineBlockKind kind) {
    switch (kind) {
      case RoutineBlockKind.workShift:
        return Icons.work_outline_rounded;
      case RoutineBlockKind.busy:
        return Icons.event_busy_outlined;
      case RoutineBlockKind.sleepTarget:
        return Icons.bedtime_outlined;
      case RoutineBlockKind.sleepLogged:
        return Icons.hotel_rounded;
    }
  }
}

/// Thanh trục 24 giờ thu gọn hiển thị tỉ lệ phân bố giấc ngủ và ca làm trong ngày.
class _Day24HourBar extends StatelessWidget {
  final List<DailyTimelineSegment> segments;

  const _Day24HourBar({required this.segments});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Container(
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                children: segments.map((seg) {
                  final left = (seg.startMinute / 1440.0) * width;
                  final segWidth =
                      ((seg.durationMinutes / 1440.0) * width).clamp(
                        4.0,
                        width,
                      );
                  final isTarget = seg.kind == RoutineBlockKind.sleepTarget;
                  final color = ResponsiveRoutineTimeline._colorForKind(
                    seg.kind,
                  );

                  return Positioned(
                    left: left,
                    top: isTarget ? 2 : 5,
                    bottom: isTarget ? 2 : 5,
                    width: segWidth,
                    child: AnimatedContainer(
                      duration: AppMotion.medium,
                      curve: AppMotion.standard,
                      decoration: BoxDecoration(
                        color: isTarget
                            ? color.withValues(alpha: 0.22)
                            : color.withValues(alpha: 0.88),
                        border: isTarget
                            ? Border.all(color: color, width: 1.5)
                            : null,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: ['00:00', '06:00', '12:00', '18:00', '24:00']
              .map(
                (mark) => Text(
                  mark,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
