import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/exercise_catalog_item.dart';
import '../../domain/entities/hard_filter_result.dart';
import '../../domain/entities/meal_catalog_item.dart';
import '../../domain/entities/recommendation_profile.dart';
import '../../domain/entities/recommendation_result.dart';
import '../../domain/usecases/get_recommendations_usecase.dart';

class RecommendationPreviewPage extends StatefulWidget {
  const RecommendationPreviewPage({
    super.key,
    required this.profile,
    required this.useCase,
    required this.plannerPageBuilder,
  });

  final RecommendationProfile profile;
  final GetRecommendationsUseCase useCase;
  final WidgetBuilder plannerPageBuilder;

  @override
  State<RecommendationPreviewPage> createState() =>
      _RecommendationPreviewPageState();
}

class _RecommendationPreviewPageState extends State<RecommendationPreviewPage> {
  late var _results = _load();

  Future<
    ({
      RecommendationResult<ExerciseCatalogItem> exercises,
      RecommendationResult<MealCatalogItem> meals,
    })
  >
  _load() async {
    final (exercises, meals) = await (
      widget.useCase.getExerciseRecommendations(profile: widget.profile),
      widget.useCase.getMealRecommendations(profile: widget.profile),
    ).wait;
    return (exercises: exercises, meals: meals);
  }

  void _openPlanner() =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: widget.plannerPageBuilder));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Gợi ý theo hồ sơ'),
      actions: [
        IconButton(
          tooltip: 'Mở lịch tuần',
          onPressed: _openPlanner,
          icon: const Icon(Icons.calendar_month_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: FutureBuilder(
        future: _results,
        builder: (context, snapshot) {
          if (snapshot.data case final results?) {
            return RecommendationPreviewView(
              exerciseResult: results.exercises,
              mealResult: results.meals,
              onReviewProfile: Navigator.of(context).canPop()
                  ? () => Navigator.of(context).pop(true)
                  : null,
              onOpenPlanner: _openPlanner,
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: AppSurfaceCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIconBadge(
                          icon: Icons.tips_and_updates_outlined,
                          color: AppColors.danger,
                          background: AppColors.dangerSoft,
                          size: 48,
                          iconSize: 24,
                        ),
                        const SizedBox(height: 12),
                        const Text('Không thể tải gợi ý.'),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () => setState(() => _results = _load()),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    ),
  );
}

/// Giao diện hiển thị gợi ý môn tập và món ăn có giải thích (độc lập với `main.dart`).
/// Dùng để nhóm trưởng tích hợp vào điều hướng chung và phục vụ widget test.
class RecommendationPreviewView extends StatelessWidget {
  final RecommendationResult<ExerciseCatalogItem> exerciseResult;
  final RecommendationResult<MealCatalogItem> mealResult;
  final ValueChanged<ExerciseCatalogItem>? onSelectExercise;
  final ValueChanged<MealCatalogItem>? onSelectMeal;
  final VoidCallback? onReviewProfile;
  final VoidCallback? onOpenPlanner;

  const RecommendationPreviewView({
    super.key,
    required this.exerciseResult,
    required this.mealResult,
    this.onSelectExercise,
    this.onSelectMeal,
    this.onReviewProfile,
    this.onOpenPlanner,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppBreakpoints.wide;
        final hPad = AppBreakpoints.horizontalPadding(constraints.maxWidth);

        final status = exerciseResult.status;
        if (exerciseResult.isEmpty &&
            mealResult.isEmpty &&
            status == mealResult.status &&
            status != RecommendationGateStatus.ready) {
          final title = switch (status) {
            RecommendationGateStatus.professionalGuidanceRequired =>
              'Hồ sơ đang dùng lịch thủ công',
            RecommendationGateStatus.underageBlocked => 'Cần xác nhận độ tuổi',
            RecommendationGateStatus.missingRequiredInput =>
              'Cần bổ sung hồ sơ',
            RecommendationGateStatus.unsafeGoalBlocked =>
              'Hãy xem lại mục tiêu',
            _ => 'Chưa thể đưa ra gợi ý',
          };
          final description =
              status == RecommendationGateStatus.professionalGuidanceRequired
              ? 'Bạn đã chọn cần hướng dẫn chuyên môn. Bạn có thể tự thêm hoạt động trong Lịch tuần.'
              : exerciseResult.emptyReason;
          return ListView(
            padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: AppEmptyState(
                    icon: Icons.tips_and_updates_outlined,
                    title: title,
                    description: description,
                    actions: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (onReviewProfile != null)
                          TextButton.icon(
                            onPressed: onReviewProfile,
                            icon: const Icon(Icons.person_outline),
                            label: const Text('Xem lại hồ sơ'),
                          ),
                        if (onOpenPlanner != null)
                          FilledButton.tonalIcon(
                            onPressed: onOpenPlanner,
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: const Text('Mở lịch tuần'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final exerciseColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              icon: Icons.directions_run_rounded,
              title: 'Gợi ý môn tập',
              color: AppColors.featureActivity,
              background: AppColors.featureActivitySoft,
              trailing: exerciseResult.isEmpty
                  ? null
                  : AppStatusPill(
                      label: '${exerciseResult.recommendations.length} gợi ý',
                      color: AppColors.featureActivity,
                      background: AppColors.featureActivitySoft,
                    ),
            ),
            const SizedBox(height: 10),
            if (exerciseResult.isEmpty)
              _EmptyNoticeCard(
                message:
                    exerciseResult.emptyReason ??
                    'Chưa có gợi ý môn tập phù hợp.',
                onReviewProfile: onReviewProfile,
              )
            else
              ...exerciseResult.recommendations.map(
                (rec) => _RecommendationCard(
                  icon: Icons.fitness_center_rounded,
                  accentColor: AppColors.featureActivity,
                  accentBg: AppColors.featureActivitySoft,
                  title: rec.item.name,
                  explanation: rec.explanation,
                  conditions: rec.conditionsSummary,
                  onSelect: onSelectExercise == null
                      ? null
                      : () => onSelectExercise!(rec.item),
                ),
              ),
          ],
        );

        final mealColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(
              icon: Icons.restaurant_menu_rounded,
              title: 'Gợi ý món ăn',
              color: AppColors.featureNutrition,
              background: AppColors.featureNutritionSoft,
              trailing: mealResult.isEmpty
                  ? null
                  : AppStatusPill(
                      label: '${mealResult.recommendations.length} gợi ý',
                      color: AppColors.featureNutrition,
                      background: AppColors.featureNutritionSoft,
                    ),
            ),
            const SizedBox(height: 10),
            if (mealResult.isEmpty)
              _EmptyNoticeCard(
                message:
                    mealResult.emptyReason ?? 'Chưa có gợi ý món ăn phù hợp.',
                onReviewProfile: onReviewProfile,
              )
            else
              ...mealResult.recommendations.map(
                (rec) => _RecommendationCard(
                  icon: Icons.restaurant_rounded,
                  accentColor: AppColors.featureNutrition,
                  accentBg: AppColors.featureNutritionSoft,
                  title: rec.item.name,
                  explanation: rec.explanation,
                  conditions: rec.conditionsSummary,
                  onSelect: onSelectMeal == null
                      ? null
                      : () => onSelectMeal!(rec.item),
                ),
              ),
          ],
        );

        return ListView(
          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: SmoothEntrance(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppNoticeBanner(
                        tone: AppBannerTone.info,
                        icon: Icons.tips_and_updates_outlined,
                        message: RecommendationResult.productRuleDisclaimer,
                      ),
                      const SizedBox(height: 16),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: exerciseColumn),
                            const SizedBox(width: 20),
                            Expanded(child: mealColumn),
                          ],
                        )
                      else ...[
                        exerciseColumn,
                        const SizedBox(height: 20),
                        mealColumn,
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
  }
}

class _RecommendationCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final String title;
  final String explanation;
  final String conditions;
  final VoidCallback? onSelect;

  const _RecommendationCard({
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.title,
    required this.explanation,
    required this.conditions,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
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
                  icon: icon,
                  color: accentColor,
                  background: accentBg,
                  size: 36,
                  iconSize: 18,
                  radius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(explanation, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(conditions, style: theme.textTheme.bodySmall),
            ),
            if (onSelect != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onSelect,
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Chọn gợi ý này'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyNoticeCard extends StatelessWidget {
  final String message;
  final VoidCallback? onReviewProfile;

  const _EmptyNoticeCard({required this.message, this.onReviewProfile});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppNoticeBanner(
          message: message,
          tone: AppBannerTone.neutral,
          icon: Icons.info_outline_rounded,
        ),
        if (onReviewProfile != null)
          TextButton(
            onPressed: onReviewProfile,
            child: const Text('Xem lại hồ sơ'),
          ),
      ],
    );
  }
}
