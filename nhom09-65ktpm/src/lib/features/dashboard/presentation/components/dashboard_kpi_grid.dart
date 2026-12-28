import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../chat/presentation/styles/chat_styles.dart';

/// Hàng 4 thẻ KPI tổng quan ở đầu trang Dashboard học tập.
class DashboardKpiGrid extends StatelessWidget {
  final int selectedYear;
  final int totalMinutes;
  final int totalSessions;
  final int topRoomStreak;
  final int bestRoomStreak;
  final String? topStreakRoomName;
  final int activeDays;
  final int activeRoomsCount;
  final int totalRoomsCount;
  final String? mostActiveRoomName;
  final int mostActiveRoomMinutes;

  const DashboardKpiGrid({
    super.key,
    required this.selectedYear,
    required this.totalMinutes,
    required this.totalSessions,
    required this.topRoomStreak,
    required this.bestRoomStreak,
    this.topStreakRoomName,
    required this.activeDays,
    required this.activeRoomsCount,
    required this.totalRoomsCount,
    this.mostActiveRoomName,
    this.mostActiveRoomMinutes = 0,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _DashboardKpiCard(
        icon: Icons.schedule_rounded,
        iconBg: ChatStyles.tealSoftBg,
        iconColor: ChatStyles.tealPrimary,
        label: 'Thời lượng học $selectedYear',
        value: '$totalMinutes phút',
        subtext: '$totalSessions buổi Video Call đã ghi nhận',
        highlightBorder: ChatStyles.tealBorder,
      ),
      _DashboardKpiCard(
        icon: Icons.local_fire_department_rounded,
        iconBg: AppColors.streakBg,
        iconColor: AppColors.streakOrange,
        label: 'Chuỗi phòng cao nhất',
        value: '$topRoomStreak ngày',
        subtext: topStreakRoomName != null
            ? 'Tại phòng: $topStreakRoomName • Kỷ lục $bestRoomStreak'
            : 'Kỷ lục phòng: $bestRoomStreak ngày',
        highlightBorder: const Color(0xFFFDBA74),
      ),
      _DashboardKpiCard(
        icon: Icons.calendar_month_rounded,
        iconBg: const Color(0xFFE0F2FE),
        iconColor: const Color(0xFF0284C7),
        label: 'Ngày hoạt động ($selectedYear)',
        value: '$activeDays ngày',
        subtext: '$activeRoomsCount/$totalRoomsCount phòng đang giữ chuỗi',
      ),
      _DashboardKpiCard(
        icon: Icons.emoji_events_rounded,
        iconBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFD97706),
        label: 'Phòng tích cực nhất',
        value: mostActiveRoomName ?? 'Chưa có',
        subtext: mostActiveRoomName != null
            ? 'Đã học $mostActiveRoomMinutes phút trong năm $selectedYear'
            : 'Tham gia buổi Video Call để bắt đầu',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return _MobileKpiCarousel(
            key: const ValueKey('mobile_kpi_carousel_full_width'),
            cards: cards,
          );
        }

        final cols = constraints.maxWidth >= 960 ? 4 : 2;
        const gap = AppSpacing.md;
        final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((card) => SizedBox(width: width, child: card))
              .toList(),
        );
      },
    );
  }
}

/// Băng chuyền vuốt ngang 1 thẻ trên Mobile (< 560px) kèm chấm chỉ vị trí + ló nhẹ thẻ kế tiếp.
class _MobileKpiCarousel extends StatefulWidget {
  final List<Widget> cards;

  const _MobileKpiCarousel({super.key, required this.cards});

  @override
  State<_MobileKpiCarousel> createState() => _MobileKpiCarouselState();
}

class _MobileKpiCarouselState extends State<_MobileKpiCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 136,
          child: ClipRect(
            child: PageView.builder(
              controller: _pageController,
              clipBehavior: Clip.hardEdge,
              itemCount: widget.cards.length,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              itemBuilder: (_, idx) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: widget.cards[idx],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.cards.length, (idx) {
            final isActive = idx == _currentPage;
            return GestureDetector(
              onTap: () => _pageController.animateToPage(
                idx,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isActive
                      ? ChatStyles.tealPrimary
                      : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _DashboardKpiCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String subtext;
  final Color? highlightBorder;

  const _DashboardKpiCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtext,
    this.highlightBorder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: highlightBorder ?? const Color(0xFFE2ECEE)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtext,
            style: const TextStyle(
              fontSize: 11.8,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
