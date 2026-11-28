import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/insight_data_source.dart';
import '../../domain/entities/weekly_insights_summary.dart';
import '../../domain/services/insights_display_formatter.dart';
import '../../domain/usecases/get_weekly_insights_usecase.dart';
import '../controllers/weekly_insights_controller.dart';

/// Widget Dashboard & tổng kết tuần độc lập (không sửa `main.dart`):
/// - Tổng hợp tỷ lệ hoàn thành, streak, thời lượng tập, giấc ngủ tự ghi và bữa ăn theo tuần.
/// - Tách bạch "Chưa ghi nhận" với "Không hoàn thành" ở mọi mục.
/// - Hiển thị rõ nguồn nhập tay / tự khai báo / thiết bị GPS / camera.
/// - Luôn gắn lưu ý phi y khoa, tuyệt đối không gọi mức kỷ luật là "điểm sức khỏe".
class WeeklyInsightsDashboardView extends StatefulWidget {
  final String ownerUid;
  final GetWeeklyInsightsUseCase useCase;
  final DateTime? initialWeekAnchor;
  final DateTime? referenceDate;

  const WeeklyInsightsDashboardView({
    super.key,
    required this.ownerUid,
    required this.useCase,
    this.initialWeekAnchor,
    this.referenceDate,
  });

  @override
  State<WeeklyInsightsDashboardView> createState() =>
      _WeeklyInsightsDashboardViewState();
}

class _WeeklyInsightsDashboardViewState
    extends State<WeeklyInsightsDashboardView> {
  late WeeklyInsightsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _buildController();
    _controller.load();
  }

  WeeklyInsightsController _buildController() {
    return WeeklyInsightsController(
      useCase: widget.useCase,
      ownerUid: widget.ownerUid,
      initialWeekAnchor: widget.initialWeekAnchor,
      fixedReferenceDate: widget.referenceDate,
    );
  }

  @override
  void didUpdateWidget(covariant WeeklyInsightsDashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.useCase != widget.useCase ||
        oldWidget.referenceDate != widget.referenceDate) {
      _controller.dispose();
      _controller = _buildController();
      _controller.load();
    } else if (oldWidget.ownerUid != widget.ownerUid) {
      _controller.updateOwner(widget.ownerUid);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final summary = _controller.summary;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final hPad = AppBreakpoints.horizontalPadding(constraints.maxWidth);

            return ListView(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1160),
                    child: SmoothEntrance(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDisclaimerBanner(context),
                          const SizedBox(height: 12),
                          _buildWeekSelector(context),
                          const SizedBox(height: 14),
                          if (_controller.isLoading && summary == null)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 56),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_controller.errorMessage case final error?)
                            _buildErrorCard(context, error)
                          else if (summary != null) ...[
                            if (_controller.isLoading)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(AppRadii.pill),
                                  ),
                                  child: LinearProgressIndicator(minHeight: 4),
                                ),
                              ),
                            _buildMetricCardsLayout(
                              context,
                              summary,
                              isWide: isWide,
                            ),
                            const SizedBox(height: 14),
                            _buildPerHabitBreakdownCard(
                              context,
                              summary.habits,
                            ),
                            const SizedBox(height: 14),
                            _buildNeutralNotesCard(context, summary),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDisclaimerBanner(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Lưu ý phạm vi tổng hợp kỷ luật',
      child: const AppNoticeBanner(
        tone: AppBannerTone.info,
        icon: Icons.info_outline_rounded,
        message: WeeklyInsightsSummary.nonMedicalDisclaimer,
      ),
    );
  }

  Widget _buildWeekSelector(BuildContext context) {
    final rangeLabel = InsightsDisplayFormatter.formatWeekRange(
      _controller.selectedWeekStart,
      _controller.selectedWeekEnd,
    );
    return AppHeroBanner(
      gradient: AppGradients.insightsHero,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      radius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Tuần trước',
                color: Colors.white,
                disabledColor: Colors.white38,
                onPressed: _controller.isLoading
                    ? null
                    : _controller.previousWeek,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: SmoothSwitcher(
                  duration: AppMotion.fast,
                  child: Row(
                    key: ValueKey(rangeLabel),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Tuần $rangeLabel',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tuần sau',
                color: Colors.white,
                disabledColor: Colors.white38,
                onPressed: _controller.isLoading || !_controller.canGoToNextWeek
                    ? null
                    : _controller.nextWeek,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          if (!_controller.isCurrentWeek)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: _controller.isLoading
                    ? null
                    : _controller.goToCurrentWeek,
                icon: const Icon(Icons.today_rounded, size: 16),
                label: const Text('Về tuần hiện tại'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, String error) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconBadge(
                icon: Icons.cloud_off_outlined,
                color: AppColors.danger,
                background: AppColors.dangerSoft,
                size: 38,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  error,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _controller.load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCardsLayout(
    BuildContext context,
    WeeklyInsightsSummary summary, {
    required bool isWide,
  }) {
    final habitCard = _buildHabitSummaryCard(context, summary.habits);
    final activityCard = _buildActivitySummaryCard(context, summary.activity);
    final sleepCard = _buildSleepSummaryCard(context, summary.sleep);
    final mealCard = _buildMealSummaryCard(context, summary.meals);

    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          habitCard,
          const SizedBox(height: 12),
          activityCard,
          const SizedBox(height: 12),
          sleepCard,
          const SizedBox(height: 12),
          mealCard,
        ],
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: habitCard),
            const SizedBox(width: 14),
            Expanded(child: activityCard),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: sleepCard),
            const SizedBox(width: 14),
            Expanded(child: mealCard),
          ],
        ),
      ],
    );
  }

  Widget _buildHabitSummaryCard(
    BuildContext context,
    WeeklyHabitInsights habits,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final progressRatio = habits.completionRatePercent == null
        ? 0.0
        : (habits.completionRatePercent! / 100.0).clamp(0.0, 1.0);
    final pctInt = (progressRatio * 100).round();

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featureHabits.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _cardHeader(
                  context,
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.featureHabits,
                  background: AppColors.featureHabitsSoft,
                  title: 'Kỷ luật thói quen & Streak',
                  sourceLabel: habits.dataSource.label,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedRingGauge(
                value: progressRatio,
                size: 46,
                strokeWidth: 4.5,
                color: AppColors.featureHabits,
                trackColor: AppColors.featureHabitsSoft,
                center: Text(
                  habits.completionRatePercent == null ? '—' : '$pctInt%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.featureHabits,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Tỷ lệ hoàn thành: ${InsightsDisplayFormatter.formatCompletionRate(habits.completionRatePercent)}',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AnimatedProgressBar(
            value: progressRatio,
            height: 7,
            valueColor: AppColors.featureHabits,
            trackColor: AppColors.featureHabitsSoft,
          ),
          const SizedBox(height: 8),
          Text(
            'Streak hiện tại cao nhất: ${habits.bestCurrentStreak} ngày • Kỷ lục: ${habits.bestLongestStreak} ngày',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statusPill(
                'Hoàn thành: ${habits.totalCompletedCount}',
                color: AppColors.success,
                background: AppColors.successSoft,
              ),
              _statusPill(
                'Bỏ qua có lý do: ${habits.skippedCount}',
                color: AppColors.warning,
                background: AppColors.warningSoft,
              ),
              _statusPill(
                'Không hoàn thành: ${habits.explicitFailedCount}',
                color: AppColors.danger,
                background: AppColors.dangerSoft,
              ),
              _statusPill(
                'Chưa ghi nhận: ${habits.totalUnloggedCount}',
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
            ],
          ),
          if (habits.dueSlotsElapsed == 0 && habits.totalHabitsCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Tuần này chưa có lượt đến hạn đã qua; các ngày chưa bấm được tính là Chưa ghi nhận.',
              style: textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActivitySummaryCard(
    BuildContext context,
    WeeklyActivityInsights activity,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final totalDays = activity.activeDaysCount + activity.unloggedDaysCount;
    final activeRatio = totalDays > 0
        ? activity.activeDaysCount / totalDays
        : 0.0;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featureActivity.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            context,
            icon: Icons.directions_run_rounded,
            color: AppColors.featureActivity,
            background: AppColors.featureActivitySoft,
            title: 'Thời lượng tập luyện theo tuần',
            sourceLabel: activity.hasData
                ? activity.dataSources.map((s) => s.label).join(' • ')
                : 'Chưa ghi nhận',
          ),
          const SizedBox(height: 14),
          Text(
            'Tổng thời lượng tập: ${activity.formattedTotalDuration}',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AnimatedProgressBar(
            value: activeRatio,
            height: 7,
            valueColor: AppColors.featureActivity,
            trackColor: AppColors.featureActivitySoft,
          ),
          const SizedBox(height: 8),
          Text(
            activity.hasData
                ? '${activity.sessionCount} buổi tập • ${InsightsDisplayFormatter.formatEstimatedDistance(activity.totalEstimatedDistanceMeters, hasGpsSession: activity.gpsSessionCount > 0)}'
                : 'Tuần này chưa có buổi tập được ghi nhận.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(
            InsightsDisplayFormatter.formatActivitySources(activity),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statusPill(
                'Đã ghi nhận: ${activity.activeDaysCount} ngày',
                color: AppColors.featureActivity,
                background: AppColors.featureActivitySoft,
              ),
              _statusPill(
                'Chưa ghi nhận: ${activity.unloggedDaysCount} ngày',
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSleepSummaryCard(
    BuildContext context,
    WeeklySleepInsights sleep,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final totalDays = sleep.loggedDaysCount + sleep.unloggedDaysCount;
    final loggedRatio = totalDays > 0 ? sleep.loggedDaysCount / totalDays : 0.0;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featureSleep.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            context,
            icon: Icons.bedtime_outlined,
            color: AppColors.featureSleep,
            background: AppColors.featureSleepSoft,
            title: 'Giấc ngủ tự ghi theo tuần',
            sourceLabel: sleep.dataSource.label,
          ),
          const SizedBox(height: 14),
          Text(
            'Trung bình ngày đã ghi: ${sleep.formattedAverageDuration}',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AnimatedProgressBar(
            value: loggedRatio,
            height: 7,
            valueColor: AppColors.featureSleep,
            trackColor: AppColors.featureSleepSoft,
          ),
          const SizedBox(height: 8),
          Text(
            sleep.hasData
                ? 'Mức tỉnh táo tự đánh giá: ${sleep.averageAlertnessScore?.toStringAsFixed(1) ?? '-'}/5'
                      '${sleep.regularityIndex == null ? '' : ' • Độ đều đặn lịch ngủ: ${sleep.regularityIndex}/100'}'
                : 'Chưa có nhật ký giấc ngủ nào trong tuần.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Nguồn: ${InsightDataSource.selfReported.label} (không đo bằng cảm biến hay thời gian tắt màn hình).',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statusPill(
                'Đã ghi nhận: ${sleep.loggedDaysCount} ngày',
                color: AppColors.featureSleep,
                background: AppColors.featureSleepSoft,
              ),
              _statusPill(
                'Chưa ghi nhận: ${sleep.unloggedDaysCount} ngày',
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
              if (sleep.daytimeSleepCount > 0)
                _statusPill(
                  'Ngủ ban ngày: ${sleep.daytimeSleepCount}',
                  color: AppColors.warning,
                  background: AppColors.warningSoft,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMealSummaryCard(
    BuildContext context,
    WeeklyMealInsights meals,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final totalDays = meals.loggedDaysCount + meals.unloggedDaysCount;
    final loggedRatio = totalDays > 0 ? meals.loggedDaysCount / totalDays : 0.0;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.featureNutrition.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            context,
            icon: Icons.restaurant_menu_rounded,
            color: AppColors.featureNutrition,
            background: AppColors.featureNutritionSoft,
            title: 'Nhật ký bữa ăn theo tuần',
            sourceLabel: meals.hasData
                ? meals.dataSources.map((s) => s.label).join(' • ')
                : 'Chưa ghi nhận',
          ),
          const SizedBox(height: 14),
          Text(
            meals.hasData
                ? 'Tổng số bữa đã ghi: ${meals.totalLogsCount} bữa'
                : 'Chưa ghi nhận bữa ăn nào trong tuần',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AnimatedProgressBar(
            value: loggedRatio,
            height: 7,
            valueColor: AppColors.featureNutrition,
            trackColor: AppColors.featureNutritionSoft,
          ),
          const SizedBox(height: 8),
          Text(
            InsightsDisplayFormatter.formatMealSources(meals),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statusPill(
                'Đã ghi nhận: ${meals.loggedDaysCount} ngày',
                color: AppColors.featureNutrition,
                background: AppColors.featureNutritionSoft,
              ),
              _statusPill(
                'Chưa ghi nhận: ${meals.unloggedDaysCount} ngày',
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerHabitBreakdownCard(
    BuildContext context,
    WeeklyHabitInsights habits,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            icon: Icons.checklist_rtl_rounded,
            title: 'Chi tiết từng thói quen trong tuần',
            color: AppColors.featureHabits,
            background: AppColors.featureHabitsSoft,
          ),
          const SizedBox(height: 12),
          if (habits.perHabit.isEmpty)
            const Text(
              'Chưa có thói quen nào được tạo. Trạng thái trống được hiển thị là Chưa ghi nhận.',
            )
          else
            for (var i = 0; i < habits.perHabit.length; i++) ...[
              if (i > 0) const Divider(height: 22),
              _buildPerHabitItem(context, habits.perHabit[i], textTheme),
            ],
        ],
      ),
    );
  }

  Widget _buildPerHabitItem(
    BuildContext context,
    HabitWeeklyBreakdown item,
    TextTheme textTheme,
  ) {
    final ratio = item.completionRatePercent == null
        ? 0.0
        : (item.completionRatePercent! / 100.0).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(item.habitName, style: textTheme.titleSmall),
            ),
            AppStatusPill(
              label: InsightsDisplayFormatter.formatCompletionRate(
                item.completionRatePercent,
              ),
              color: AppColors.primaryDark,
              background: AppColors.primarySoft,
            ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedProgressBar(value: ratio, height: 5),
        const SizedBox(height: 6),
        Text(
          'Hoàn thành: ${InsightsDisplayFormatter.formatCompletionRate(item.completionRatePercent)} • '
          'Streak hiện tại: ${item.currentStreak} ngày • '
          'Không hoàn thành: ${item.explicitFailedCount} • '
          'Chưa ghi nhận: ${item.totalUnloggedCount}',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: item.days.map((cell) {
            final (bg, fg) = _resolutionColors(cell.resolution);
            return AppStatusPill(
              label:
                  '${InsightsDisplayFormatter.shortWeekdayLabel(cell.date)}: ${cell.resolution.label}',
              color: fg,
              background: bg,
            );
          }).toList(),
        ),
      ],
    );
  }

  static (Color bg, Color fg) _resolutionColors(HabitDayResolution res) {
    return switch (res) {
      HabitDayResolution.completed => (
        AppColors.successSoft,
        AppColors.success,
      ),
      HabitDayResolution.skipped => (
        AppColors.warningSoft,
        AppColors.warning,
      ),
      HabitDayResolution.failed => (
        AppColors.dangerSoft,
        AppColors.danger,
      ),
      HabitDayResolution.unlogged ||
      HabitDayResolution.pendingToday ||
      HabitDayResolution.upcoming ||
      HabitDayResolution.restOrPaused ||
      HabitDayResolution.notApplicable => (
        AppColors.surfaceSoft,
        AppColors.textSecondary,
      ),
    };
  }

  Widget _buildNeutralNotesCard(
    BuildContext context,
    WeeklyInsightsSummary summary,
  ) {
    final notes = InsightsDisplayFormatter.buildNeutralWeeklyNotes(summary);
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            icon: Icons.summarize_outlined,
            title: 'Ghi chú tổng kết tuần',
            color: AppColors.featureInsights,
            background: AppColors.featureInsightsSoft,
          ),
          const SizedBox(height: 12),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '• $note',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardHeader(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    required String sourceLabel,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIconBadge(
          icon: icon,
          color: color,
          background: background,
          size: 38,
          iconSize: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                'Nguồn: $sourceLabel',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusPill(
    String label, {
    required Color color,
    required Color background,
  }) {
    return AppStatusPill(label: label, color: color, background: background);
  }
}
