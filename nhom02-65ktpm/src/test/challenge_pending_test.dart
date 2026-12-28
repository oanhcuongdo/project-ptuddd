import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutritrack_ai/application/build_weekly_report.dart';
import 'package:nutritrack_ai/application/challenge_service.dart';
import 'package:nutritrack_ai/application/session_service.dart';
import 'package:nutritrack_ai/core/di/injection_container.dart';
import 'package:nutritrack_ai/core/strings/challenge_strings.dart';
import 'package:nutritrack_ai/domain/entities/challenge.dart';
import 'package:nutritrack_ai/domain/entities/meal.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/repositories/challenge_repository.dart';
import 'package:nutritrack_ai/domain/repositories/meal_repository.dart';
import 'package:nutritrack_ai/domain/rules/vn_calendar.dart';
import 'package:nutritrack_ai/presentation/screens/challenge/challenge_section.dart';

import 'helpers/fixtures.dart';

class _Session extends Fake with ChangeNotifier implements SessionService {
  @override
  String get uid => 'user';

  @override
  Goal get goal => Goal.lessSugar;

  @override
  UserProfile? get profile => null;
}

class _Meals extends Fake implements MealRepository {
  _Meals(this._all);

  List<Meal> _all;
  final _changes = StreamController<void>.broadcast();

  void replace(List<Meal> meals) {
    _all = meals;
    _changes.add(null);
  }

  List<Meal> _between(DateTime start, DateTime end) =>
      _all.where((m) => !m.eatenAt.isBefore(start) && m.eatenAt.isBefore(end)).toList();

  @override
  Stream<List<Meal>> watchMealsBetween(String uid, DateTime startUtc, DateTime endUtc) async* {
    yield _between(startUtc, endUtc);
    yield* _changes.stream.map((_) => _between(startUtc, endUtc));
  }

  @override
  Future<List<Meal>> getMealsBetween(String uid, DateTime startUtc, DateTime endUtc) async =>
      _between(startUtc, endUtc);
}

class _Challenges extends Fake implements ChallengeRepository {
  _Challenges([Challenge? challenge]) : all = [?challenge];

  List<Challenge> all;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Challenge>> watchChallenges(String uid) async* {
    yield all;
    yield* _changes.stream.map((_) => all);
  }

  @override
  Future<List<Challenge>> getChallenges(String uid) async => all;

  @override
  String saveChallenge(String uid, Challenge challenge) {
    all = [challenge];
    _changes.add(null);
    return challenge.id ?? '';
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('vi_VN'));

  final lastWeek = VnCalendar.weekStartOf(DateTime.now()).subtract(const Duration(days: 7));
  final start = VnCalendar.weekRangeUtc(lastWeek).start;
  List<Meal> week(Set<LevelAttribute> known, Level sugar) => [
        for (var day = 0; day < 7; day++)
          meal(start.add(Duration(days: day, hours: 12)), [
            food(name: 'Trà sữa', category: FoodCategory.drink, sugar: sugar).copyWith(
              serving: const Serving(sugar: SugarChoice.seventy),
              knownLevels: known,
            ),
          ]),
      ];

  void register(_Meals meals, _Challenges challenges) {
    final session = _Session();
    sl.registerSingleton<ChallengeService>(
      ChallengeService(challenges, meals, BuildWeeklyReport(meals, session), session),
    );
    addTearDown(sl.reset);
  }

  testWidgets('7 ly 70% chưa rõ độ ngọt: chưa chốt, chọn mức xong thì chốt ngay', (tester) async {
    final meals = _Meals(week({}, Level.high));
    final challenges = _Challenges(Challenge(
      id: 'w',
      type: ChallengeType.maxSugaryDrinks,
      weekStart: VnCalendar.dateKey(lastWeek),
      target: 3,
    ));
    register(meals, challenges);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: ChallengeSection(showHistory: true))),
    ));
    await tester.pumpAndSettle();
    expect(challenges.all.single.status, ChallengeStatus.active);
    expect(find.text(ChallengeStrings.pending), findsOneWidget);
    expect(find.text(ChallengeStrings.pendingHint), findsOneWidget);

    meals.replace(week({LevelAttribute.sugar}, Level.high));
    await tester.pumpAndSettle();
    expect(challenges.all.single.status, ChallengeStatus.failed);
    expect(challenges.all.single.progress, 7);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Thẻ thử thách mới không tràn viền ở máy hẹp, chữ to', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    register(_Meals([]), _Challenges());
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(320, 900), textScaler: TextScaler.linear(1.5)),
        child: Scaffold(body: SingleChildScrollView(child: ChallengeSection())),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(ChallengeStrings.accept), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
