import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../chat/presentation/styles/chat_styles.dart';
import '../../data/models/learning_activity_model.dart';

/// Ma trận nhiệt hoạt động 365 ngày kiểu GitHub Contribution Graph:
/// - 52–53 cột tuần × 7 hàng thứ (`T2 -> CN`)
/// - 5 cấp độ màu xanh ngọc BuddyTalk (`Ít -> Nhiều`) theo số phút học mỗi ngày
/// - Hỗ trợ bộ chọn năm (`2026`, `2025`, `2024`...) và Tooltip chi tiết khi rê chuột
class GithubActivityHeatmap extends StatelessWidget {
  final int selectedYear;
  final List<int> availableYears;
  final ValueChanged<int> onSelectYear;
  final List<List<HeatmapDayCell>> weeks;
  final int totalMinutes;
  final int totalSessions;
  final int activeDays;
  final String? selectedRoomName;
  final bool isLoading;

  const GithubActivityHeatmap({
    super.key,
    required this.selectedYear,
    required this.availableYears,
    required this.onSelectYear,
    required this.weeks,
    required this.totalMinutes,
    required this.totalSessions,
    required this.activeDays,
    this.selectedRoomName,
    this.isLoading = false,
  });

  static const List<Color> intensityPalette = [
    Color(0xFFEEF2F6), // 0: chưa học
    Color(0xFF99F6E4), // 1: 1–9 phút
    Color(0xFF2DD4BF), // 2: 10–19 phút
    Color(0xFF0D9488), // 3: 20–39 phút
    Color(0xFF115E59), // 4: >= 40 phút
  ];

  static const double _cellSize = 13.0;
  static const double _cellGap = 3.0;

  @override
  Widget build(BuildContext context) {
    final scopeSuffix =
        selectedRoomName != null ? ' • Phòng "$selectedRoomName"' : '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ChatStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Tổng hoạt động trong năm + Bộ chọn năm kiểu GitHub
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$totalMinutes phút học trong năm $selectedYear$scopeSuffix',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$totalSessions buổi Video Call • $activeDays ngày có hoạt động',
                    style: ChatStyles.metaText,
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: availableYears.map((year) {
                  final active = year == selectedYear;
                  return InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onSelectYear(year),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? ChatStyles.tealPrimary
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: active
                              ? ChatStyles.tealPrimary
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        '$year',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ma trận 52–53 tuần × 7 ngày (cuộn ngang mượt trên màn hẹp)
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: CircularProgressIndicator(color: ChatStyles.tealPrimary),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFBFDFF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2ECEE)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildMatrixGrid(),
              ),
            ),

          const SizedBox(height: 12),

          // Footer chú giải Ít -> Nhiều giống GitHub
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text(
                'Di chuột vào từng ô để xem số phút và số buổi Video Call trong ngày',
                style: TextStyle(fontSize: 11.8, color: AppColors.textMuted),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ít',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  for (final color in intensityPalette)
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: const Color(0xFFCBD5E1).withValues(alpha: 0.45),
                          width: 0.6,
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  const Text(
                    'Nhiều',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixGrid() {
    final monthLabelsByCol = <int, String>{};
    var lastMonth = -1;
    for (var col = 0; col < weeks.length; col++) {
      // Tìm ngày đầu tiên thuộc năm đang chọn trong cột tuần này
      HeatmapDayCell? firstInYear;
      for (final cell in weeks[col]) {
        if (cell.isInSelectedYear) {
          firstInYear = cell;
          break;
        }
      }
      if (firstInYear != null && firstInYear.date.month != lastMonth) {
        monthLabelsByCol[col] = 'Th${firstInYear.date.month}';
        lastMonth = firstInYear.date.month;
      }
    }

    const step = _cellSize + _cellGap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hàng nhãn Tháng (Th1 -> Th12)
        Padding(
          padding: const EdgeInsets.only(left: 28, bottom: 6),
          child: SizedBox(
            width: weeks.length * step,
            height: 16,
            child: Stack(
              children: monthLabelsByCol.entries.map((entry) {
                return Positioned(
                  left: entry.key * step,
                  top: 0,
                  child: Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Lưới chính: Cột nhãn Thứ bên trái + Các cột tuần
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(7, (row) {
                  final label = switch (row) {
                    0 => 'T2',
                    2 => 'T4',
                    4 => 'T6',
                    6 => 'CN',
                    _ => '',
                  };
                  return SizedBox(
                    height: _cellSize + (row < 6 ? _cellGap : 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(weeks.length, (col) {
                final week = weeks[col];
                return Padding(
                  padding: EdgeInsets.only(
                    right: col < weeks.length - 1 ? _cellGap : 0,
                  ),
                  child: Column(
                    children: List.generate(7, (row) {
                      final cell = week[row];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: row < 6 ? _cellGap : 0,
                        ),
                        child: _HeatmapSquare(
                          cell: cell,
                          size: _cellSize,
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeatmapSquare extends StatelessWidget {
  final HeatmapDayCell cell;
  final double size;

  const _HeatmapSquare({
    required this.cell,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (!cell.isInSelectedYear) {
      return SizedBox(width: size, height: size);
    }

    final color = GithubActivityHeatmap.intensityPalette[cell.intensityLevel];
    final dd = cell.date.day.toString().padLeft(2, '0');
    final mm = cell.date.month.toString().padLeft(2, '0');
    final tooltipText = cell.totalMinutes > 0
        ? '$dd/$mm/${cell.date.year} • Đã học ${cell.totalMinutes} phút (${cell.sessionCount} buổi Video Call)'
        : '$dd/$mm/${cell.date.year} • Chưa có buổi học';

    return Tooltip(
      message: tooltipText,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: cell.isToday
                ? ChatStyles.tealDark
                : const Color(0xFF94A3B8).withValues(alpha: 0.22),
            width: cell.isToday ? 1.5 : 0.6,
          ),
        ),
      ),
    );
  }
}
