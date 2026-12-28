import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../application/meal_queries.dart';
import '../../../application/meal_trash_actions.dart';
import '../../../application/relog_meal.dart';
import '../../../application/session_service.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/result.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/strings/diary_strings.dart';
import '../../../core/strings/home_strings.dart';
import '../../../core/theme/level_colors.dart';
import '../../../domain/entities/favorite_food.dart';
import '../../../domain/entities/meal.dart';
import '../../../domain/enums.dart';
import '../../../domain/rules/daily_coach.dart';
import '../../../domain/rules/daily_nutrition.dart';
import '../../utils/formatters.dart';
import '../../utils/serving_labels.dart';
import '../../widgets/bowl_mascot.dart';
import '../../widgets/day_nutrition_builder.dart';
import '../../widgets/disclaimer_note.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/food_art.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/shimmer_box.dart';
import '../challenge/challenge_section.dart';
import '../menu/menu_scan_screen.dart';
import '../relog/relog_screen.dart';
import '../review/review_meal_screen.dart';
import '../scan/scan_options_sheet.dart';

/// Trang chủ: lời chào, "Bát hôm nay" kèm gợi ý, các bữa trong ngày, thử thách,
/// "Ăn lại" và 3 bữa gần nhất.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = sl<SessionService>();
    final theme = Theme.of(context);
    return Scaffold(
      // Không có AppBar nên tự chọn màu biểu tượng thanh trạng thái.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: theme.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 104),
            children: [
              // Lời chào cập nhật ngay khi đổi tên/mục tiêu trong Hồ sơ.
              ListenableBuilder(
                listenable: session,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      HomeStrings.greeting(session.profile?.displayName ?? ''),
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      HomeStrings.goalLine(AppStrings.goal(session.goal)),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DayNutritionBuilder(
                builder: (context, coach) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BowlOfToday(coach: coach),
                    const SizedBox(height: 24),
                    _MealSlots(day: coach.day),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const ChallengeSection(),
              const SizedBox(height: 20),
              const _RelogShortcut(),
              const _RecentMeals(),
              const SizedBox(height: 16),
              const DisclaimerNote(full: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chiếc bát phản ánh nhật ký trong ngày, kèm món nên thử ở bữa tới.
class _BowlOfToday extends StatefulWidget {
  const _BowlOfToday({required this.coach});

  final DailyCoach coach;

  @override
  State<_BowlOfToday> createState() => _BowlOfTodayState();
}

class _BowlOfTodayState extends State<_BowlOfToday> {
  int _idea = 0;
  bool _showReason = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final day = widget.coach.day;
    final next = widget.coach.nextMeal;
    final dish = next.ideas[_idea % next.ideas.length];
    final still = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        HomeStrings.bowlTitle(day),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        HomeStrings.bowlSubtitle(day),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                HoppingBowl(content: BowlContent.of(day), trigger: _idea, size: 136),
              ],
            ),
          ),
          Material(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    HomeStrings.nextMeal,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: still ? Duration.zero : const Duration(milliseconds: 220),
                    layoutBuilder: (child, previous) =>
                        Stack(alignment: Alignment.centerLeft, children: [...previous, ?child]),
                    child: Text(dish, key: ValueKey(dish), style: theme.textTheme.titleLarge),
                  ),
                  const SizedBox(height: 12),
                  // Tự xuống dòng khi màn hình hẹp hoặc người dùng đặt chữ to.
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => MenuScanScreen.open(context),
                        icon: const Icon(Icons.document_scanner_outlined, size: 18),
                        label: const Text(HomeStrings.scanMenu),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _idea = (_idea + 1) % next.ideas.length),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(HomeStrings.shuffle),
                      ),
                    ],
                  ),
                  Semantics(
                    button: true,
                    expanded: _showReason,
                    child: InkWell(
                      onTap: () => setState(() => _showReason = !_showReason),
                      borderRadius: BorderRadius.circular(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                HomeStrings.why,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            AnimatedRotation(
                              turns: _showReason ? 0.5 : 0,
                              duration: still ? Duration.zero : const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.expand_more_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: still ? Duration.zero : const Duration(milliseconds: 180),
                    alignment: Alignment.topCenter,
                    child: _showReason
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(next.reason, style: theme.textTheme.bodyMedium),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bốn bữa trong ngày: chạm bữa đã ghi để xem, chạm ô trống để ghi.
class _MealSlots extends StatelessWidget {
  const _MealSlots({required this.day});

  final DailyNutrition day;

  @override
  Widget build(BuildContext context) {
    final notes = [
      if (day.sugaryDrinks > 0) HomeStrings.sugaryDrinks(day.sugaryDrinks),
      if (day.sweetFoods > 0) HomeStrings.sweetFoods(day.sweetFoods),
      if (day.highFatMeals > 0) HomeStrings.fattyMeals(day.highFatMeals),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(title: HomeStrings.today),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final type in MealType.values)
              Expanded(
                child: _MealSlot(type: type, meal: day.byType[type]),
              ),
          ],
        ),
        if (day.mealCount > 0) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final note in notes) _DayNote(note, tone: LevelTone.caution),
              if (day.unratedDrinks > 0)
                _DayNote(HomeStrings.unratedDrinks(day.unratedDrinks), tone: LevelTone.neutral),
              if (day.vegMeals > 0)
                _DayNote(HomeStrings.vegMeals(day.vegMeals), tone: LevelTone.good),
              if (day.proteinMeals > 0)
                _DayNote(HomeStrings.proteinMeals(day.proteinMeals), tone: LevelTone.good),
            ],
          ),
        ],
      ],
    );
  }
}

class _MealSlot extends StatelessWidget {
  const _MealSlot({required this.type, this.meal});

  final MealType type;
  final Meal? meal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meal = this.meal;
    return Semantics(
      button: true,
      label: meal == null ? HomeStrings.addMeal(type) : null,
      excludeSemantics: meal == null,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => meal == null
            ? ScanOptionsSheet.show(context)
            : ReviewMealScreen.openExisting(context, meal),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              if (meal == null)
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outline, width: 1.4),
                  ),
                  child: Icon(Icons.add_rounded, color: scheme.onSurfaceVariant),
                )
              else
                FoodBadge(category: _mainCategory(meal), size: 60),
              const SizedBox(height: 6),
              Text(HomeStrings.slot(type), style: theme.textTheme.labelLarge),
              if (meal != null)
                Text(
                  Formatters.time(meal.eatenAt),
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ưu tiên món chính để hình đại diện đúng với bữa hơn.
  static FoodCategory _mainCategory(Meal meal) {
    final categories = meal.items.map((i) => i.category);
    return categories.contains(FoodCategory.mainDish) ? FoodCategory.mainDish : categories.first;
  }
}

class _DayNote extends StatelessWidget {
  const _DayNote(this.text, {required this.tone});

  final String text;
  final LevelTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LevelColors.colorsOf(tone, theme.brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: theme.textTheme.labelMedium?.copyWith(color: colors.foreground)),
    );
  }
}

/// Lối tắt "Ăn lại": các món hay ăn, chạm 1 lần để ghi lại.
class _RelogShortcut extends StatefulWidget {
  const _RelogShortcut();

  @override
  State<_RelogShortcut> createState() => _RelogShortcutState();
}

class _RelogShortcutState extends State<_RelogShortcut> {
  late final Stream<List<FavoriteFood>> _stream = sl<MealQueries>().watchFavorites();

  void _relog(FavoriteFood favorite) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (sl<RelogMeal>()(favorite)) {
      case Ok(:final value):
        messenger.showSnackBar(
          SnackBar(
            content: Text(RelogStrings.logged(favorite.serving.describe(favorite.name))),
            action: SnackBarAction(
              label: AppStrings.undo,
              onPressed: () => sl<MealTrashActions>().deleteForever(value),
            ),
          ),
        );
      case Err(:final failure):
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FavoriteFood>>(
      stream: _stream,
      builder: (context, snapshot) {
        final favorites = snapshot.data ?? const <FavoriteFood>[];
        if (favorites.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: HomeStrings.relogShortcut,
              action: HomeStrings.seeAll,
              onAction: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const RelogScreen())),
            ),
            // Cuộn sát mép màn hình, chiều cao theo nội dung để không cắt chữ to.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final f in favorites.take(8)) ...[
                      _RelogCard(favorite: f, onTap: () => _relog(f)),
                      const SizedBox(width: 10),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}

class _RelogCard extends StatelessWidget {
  const _RelogCard({required this.favorite, required this.onTap});

  final FavoriteFood favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final serving = favorite.serving.summary;
    return SizedBox(
      width: 148,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FoodArt.category(favorite.category, size: 38),
                    Icon(Icons.add_circle_rounded, color: theme.colorScheme.primary, size: 26),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  favorite.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                if (serving.isNotEmpty)
                  Text(
                    serving,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3 bữa gần nhất.
class _RecentMeals extends StatefulWidget {
  const _RecentMeals();

  @override
  State<_RecentMeals> createState() => _RecentMealsState();
}

class _RecentMealsState extends State<_RecentMeals> {
  late final Stream<List<Meal>> _stream = sl<MealQueries>().watchRecent(limit: 3);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(title: HomeStrings.recentMeals),
        StreamBuilder<List<Meal>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Column(children: [ShimmerBox(), ShimmerBox()]);
            }
            final meals = snapshot.data!;
            if (meals.isEmpty) {
              return EmptyState(
                icon: Icons.ramen_dining_outlined,
                title: HomeStrings.noMealsYet,
                message: HomeStrings.noMealsHint,
                actionLabel: HomeStrings.scanFirst,
                onAction: () => ScanOptionsSheet.show(context),
              );
            }
            return Column(
              children: [
                for (final meal in meals)
                  MealCard(
                    meal: meal,
                    showDate: true,
                    onTap: () => ReviewMealScreen.openExisting(context, meal),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (action != null)
            TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)),
              onPressed: onAction,
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}
