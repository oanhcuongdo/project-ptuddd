import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/routes/session_management_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../../chat/presentation/styles/chat_styles.dart';
import '../components/activity_bar_chart.dart';
import '../components/dashboard_kpi_grid.dart';
import '../components/github_activity_heatmap.dart';
import '../components/room_contribution_card.dart';
import '../providers/dashboard_provider.dart';

/// Trang Dashboard học tập kiểu GitHub (thay thế hoàn toàn Bảng chuỗi cũ):
/// - Bộ lọc theo Phòng học & Năm (`2026`, `2025`, `2024`...)
/// - 4 thẻ KPI tổng quan
/// - Ma trận nhiệt 365 ngày kiểu GitHub (`GithubActivityHeatmap`)
/// - Biểu đồ cột (`7 ngày` / `12 tháng`) + Phân bổ theo phòng đang tham gia
/// - Nhật ký hoạt động các buổi Video Call trong năm
class LearningDashboardTab extends StatefulWidget {
  const LearningDashboardTab({super.key});

  @override
  State<LearningDashboardTab> createState() => _LearningDashboardTabState();
}

class _LearningDashboardTabState extends State<LearningDashboardTab> {
  String? _loadedForUserId;

  void _ensureLoaded(String? userId) {
    if (userId == null || userId == _loadedForUserId) return;
    _loadedForUserId = userId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DashboardProvider>().loadDashboard(userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().currentProfile;
    final dashboard = context.watch<DashboardProvider>();
    final userId = profile?.userId;

    _ensureLoaded(userId);

    final roomBreakdown = dashboard.roomBreakdown;
    String? selectedRoomName;
    if (dashboard.selectedRoomId != null) {
      for (final r in roomBreakdown) {
        if (r.conversationId == dashboard.selectedRoomId) {
          selectedRoomName = r.roomName;
          break;
        }
      }
    }

    final mostActiveRoom = roomBreakdown.isNotEmpty &&
            roomBreakdown.first.totalMinutes > 0
        ? roomBreakdown.first
        : null;

    final barPoints = dashboard.chartRange == DashboardChartRange.week7Days
        ? dashboard.weeklyBarPoints
        : dashboard.monthlyBarPoints;

    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(SessionManagementRoutes.timer),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Bắt đầu buổi luyện tập'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 1. Hàng 4 thẻ KPI tổng quan
              DashboardKpiGrid(
                selectedYear: dashboard.selectedYear,
                totalMinutes: dashboard.totalMinutesInYear,
                totalSessions: dashboard.totalSessionsInYear,
                topRoomStreak: dashboard.topRoomStreak,
                bestRoomStreak: dashboard.bestRoomStreak,
                topStreakRoomName: dashboard.topStreakRoomName,
                activeDays: dashboard.activeDaysInYear,
                activeRoomsCount: dashboard.activeRoomsCount,
                totalRoomsCount: dashboard.joinedRooms.length,
                mostActiveRoomName: mostActiveRoom?.roomName,
                mostActiveRoomMinutes: mostActiveRoom?.totalMinutes ?? 0,
              ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Ma trận nhiệt 365 ngày kiểu GitHub + Bộ chọn năm
              GithubActivityHeatmap(
                selectedYear: dashboard.selectedYear,
                availableYears: dashboard.availableYears,
                onSelectYear: dashboard.selectYear,
                weeks: dashboard.heatmapWeeks,
                totalMinutes: dashboard.totalMinutesInYear,
                totalSessions: dashboard.totalSessionsInYear,
                activeDays: dashboard.activeDaysInYear,
                selectedRoomName: selectedRoomName,
                isLoading: dashboard.isLoading &&
                    dashboard.filteredRecords.isEmpty &&
                    dashboard.joinedRooms.isEmpty,
              ),
              const SizedBox(height: AppSpacing.lg),

              // 3. Biểu đồ cột (7 ngày / 12 tháng) + Phân bổ theo phòng học
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 920;

                  final barChart = ActivityBarChart(
                    range: dashboard.chartRange,
                    onRangeChanged: dashboard.setChartRange,
                    points: barPoints,
                    selectedYear: dashboard.selectedYear,
                  );

                  final roomCard = RoomContributionCard(
                    rooms: roomBreakdown,
                    selectedYear: dashboard.selectedYear,
                    selectedRoomId: dashboard.selectedRoomId,
                    onSelectRoom: dashboard.selectRoom,
                  );

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: barChart),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(flex: 5, child: roomCard),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      barChart,
                      const SizedBox(height: AppSpacing.lg),
                      roomCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // 4. Nhật ký hoạt động các buổi Video Call trong năm
              RecentActivityTimelineCard(
                records: dashboard.filteredRecords,
                selectedYear: dashboard.selectedYear,
                selectedRoomName: selectedRoomName,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [ChatStyles.tealDark, ChatStyles.tealLight],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: ChatStyles.tealPrimary.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.dashboard_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dashboard học tập', style: ChatStyles.pageTitle),
              SizedBox(height: 2),
              Text(
                'Thống kê hoạt động học theo năm, tháng, ngày và từng phòng học bạn tham gia',
                style: ChatStyles.pageSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
