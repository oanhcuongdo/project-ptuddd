import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutritrack_ai/application/build_weekly_report.dart';
import 'package:nutritrack_ai/application/challenge_service.dart';
import 'package:nutritrack_ai/application/meal_queries.dart';
import 'package:nutritrack_ai/application/session_service.dart';
import 'package:nutritrack_ai/core/di/injection_container.dart';
import 'package:nutritrack_ai/core/strings/home_strings.dart';
import 'package:nutritrack_ai/core/theme/app_theme.dart';
import 'package:nutritrack_ai/domain/entities/challenge.dart';
import 'package:nutritrack_ai/domain/entities/favorite_food.dart';
import 'package:nutritrack_ai/domain/entities/meal.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/repositories/challenge_repository.dart';
import 'package:nutritrack_ai/domain/repositories/favorite_repository.dart';
import 'package:nutritrack_ai/domain/repositories/meal_repository.dart';
import 'package:nutritrack_ai/domain/rules/vn_calendar.dart';
import 'package:nutritrack_ai/presentation/screens/home/home_screen.dart';
import 'package:nutritrack_ai/presentation/widgets/bowl_mascot.dart';
import 'package:nutritrack_ai/presentation/widgets/challenge_slots.dart';
import 'package:nutritrack_ai/presentation/widgets/food_art.dart';

import '../../helpers/fixtures.dart';

class _Session extends Fake with ChangeNotifier implements SessionService {
  @override
  final UserProfile profile = const UserProfile(
    uid: 'u',
    displayName: 'Nguyễn Trần Khánh Linh',
    goal: Goal.lessSugar,
    ageConfirmed: true,
  );
  @override
  Goal get goal => profile.goal;
  @override
  String get uid => 'u';
}

class _Meals extends Fake implements MealRepository {
  _Meals(this.meals);
  final List<Meal> meals;
  List<Meal> _between(DateTime start, DateTime end) =>
      meals.where((m) => !m.eatenAt.isBefore(start) && m.eatenAt.isBefore(end)).toList();
  @override
  Stream<List<Meal>> watchMealsBetween(String uid, DateTime start, DateTime end) =>
      Stream.value(_between(start, end));
  @override
  Future<List<Meal>> getMealsBetween(String uid, DateTime start, DateTime end) async =>
      _between(start, end);
  @override
  Stream<List<Meal>> watchRecentMeals(String uid, {int limit = 3}) =>
      Stream.value(meals.take(limit).toList());
}

class _Favorites extends Fake implements FavoriteRepository {
  _Favorites(this.items);
  final List<FavoriteFood> items;
  @override
  Stream<List<FavoriteFood>> watchFavorites(String uid, {int limit = 20}) => Stream.value(items);
}

class _Challenges extends Fake implements ChallengeRepository {
  _Challenges(this.items);
  final List<Challenge> items;
  @override
  Stream<List<Challenge>> watchChallenges(String uid) => Stream.value(items);
  @override
  Future<List<Challenge>> getChallenges(String uid) async => items;
}

void main() {
  setUpAll(() => initializeDateFormatting('vi_VN'));
  tearDown(() => sl.reset());

  final now = DateTime.now().toUtc();
  // Ngay đầu ngày giờ Việt Nam để kiểm thử không phụ thuộc lúc chạy.
  final eatenAt = VnCalendar.startOfVnDateUtc(VnCalendar.vnDateOf(now));
  Meal meal(MealType type, {Level veg = Level.low, Level sugar = Level.low}) => Meal(
        id: type.value,
        eatenAt: eatenAt,
        mealType: type,
        inputMethod: InputMethod.photo,
        items: [
          food(
            name: 'Cơm gà xối mỡ kèm canh rong biển',
            category: FoodCategory.mainDish,
            sugar: sugar,
            veg: veg,
            protein: Level.medium,
          ),
        ],
      );

  Future<void> pumpHome(
    WidgetTester tester, {
    List<Meal> meals = const [],
    List<FavoriteFood> favorites = const [],
    List<Challenge> challenges = const [],
    Size size = const Size(393, 2400),
    double textScale = 1,
    ThemeData? theme,
  }) async {
    final session = _Session();
    final repo = _Meals(meals);
    final report = BuildWeeklyReport(repo, session);
    sl.registerSingleton<SessionService>(session);
    sl.registerSingleton<MealQueries>(MealQueries(repo, _Favorites(favorites), session));
    sl.registerSingleton<ChallengeService>(
        ChallengeService(_Challenges(challenges), repo, report, session));
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: const HomeScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  // Gỡ cây widget để DayNutritionBuilder hủy hẹn giờ nửa đêm.
  Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  BowlContent bowl(WidgetTester tester) =>
      tester.widget<HoppingBowl>(find.byType(HoppingBowl)).content;

  testWidgets('new user sees an empty bowl and four slots to fill', (tester) async {
    await pumpHome(tester);
    expect(find.text('Bát hôm nay còn trống'), findsOneWidget);
    expect(bowl(tester), const BowlContent());
    expect(find.byIcon(Icons.add_rounded), findsNWidgets(4));
    expect(find.text(HomeStrings.noMealsYet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('bowl reflects the meals logged today', (tester) async {
    await pumpHome(tester, meals: [meal(MealType.breakfast), meal(MealType.lunch)]);
    expect(find.text('Bát hôm nay chưa có rau'), findsOneWidget);
    expect(bowl(tester), const BowlContent(fill: 2, protein: true));
    expect(find.byIcon(Icons.add_rounded), findsNWidgets(2));
    await close(tester);
  });

  testWidgets('a meal with vegetables adds leaves to the bowl', (tester) async {
    await pumpHome(tester, meals: [meal(MealType.dinner, veg: Level.high)]);
    expect(find.text('Bát hôm nay có rau, có đạm'), findsOneWidget);
    expect(bowl(tester), const BowlContent(fill: 1, veg: true, protein: true));
    await close(tester);
  });

  testWidgets('shuffle changes the dish and the reason opens on tap', (tester) async {
    await pumpHome(tester, meals: [meal(MealType.lunch)]);
    String dish() => tester
        .widget<Text>(find.descendant(
            of: find.byType(AnimatedSwitcher).first, matching: find.byType(Text)))
        .data!;
    final first = dish();
    await tester.tap(find.text(HomeStrings.shuffle));
    await tester.pumpAndSettle();
    expect(dish(), isNot(first));

    expect(find.textContaining('trà không thêm đường'), findsNothing);
    await tester.tap(find.text(HomeStrings.why));
    await tester.pumpAndSettle();
    expect(find.textContaining('trà không thêm đường'), findsOneWidget);
    await close(tester);
  });

  testWidgets('challenge shows one slot per drink', (tester) async {
    await pumpHome(tester, challenges: [
      Challenge(
        id: 'c',
        type: ChallengeType.maxSugaryDrinks,
        weekStart: VnCalendar.dateKey(VnCalendar.weekStartOf(now)),
        target: 3,
        progress: 0,
      ),
    ]);
    expect(find.byType(ChallengeSlots), findsOneWidget);
    expect(
      find.descendant(of: find.byType(ChallengeSlots), matching: find.byType(FoodArt)),
      findsNWidgets(3),
    );
    await close(tester);
  });

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets('fits a narrow screen with large text (${theme.brightness.name})', (tester) async {
      await pumpHome(
        tester,
        size: const Size(320, 4200),
        textScale: 1.6,
        theme: theme,
        meals: [for (final type in MealType.values) meal(type, sugar: Level.high)],
        favorites: [
          for (var i = 0; i < 3; i++)
            FavoriteFood(
              id: '$i',
              name: 'Trà sữa trân châu đường đen size lớn',
              category: FoodCategory.drink,
              levels: food(name: 'x', category: FoodCategory.drink).levels,
              useCount: 2,
            ),
        ],
        challenges: [
          Challenge(
            id: 'c',
            type: ChallengeType.vegMeals,
            weekStart: VnCalendar.dateKey(VnCalendar.weekStartOf(now)),
            target: 7,
            progress: 2,
          ),
        ],
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
