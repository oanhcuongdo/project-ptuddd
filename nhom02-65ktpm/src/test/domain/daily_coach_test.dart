import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/challenge_rules.dart';
import 'package:nutritrack_ai/domain/rules/daily_coach.dart';
import 'package:nutritrack_ai/domain/rules/daily_nutrition.dart';

import '../helpers/fixtures.dart';

void main() {
  final at = vn(2026, 12, 1, 15, 30);
  final drink = sugaryDrink();
  final empty = DailyNutrition.fromMeals([], at: at);
  final day = DailyNutrition.fromMeals([
    meal(vn(2026, 12, 1, 8), [drink.copyWith(name: 'Cà phê sữa')]),
    meal(vn(2026, 12, 1, 12), [
      food(name: 'Gà rán', fat: Level.high),
      food(fat: Level.high),
      drink.copyWith(name: 'Nước ngọt'),
    ]),
  ], at: at);

  test('Ngày VN bỏ bữa đã xóa, tương lai, hôm qua và chính bữa đang sửa', () {
    final result = DailyNutrition.fromMeals(
      [
        meal(vn(2026, 11, 30, 23, 59), [drink]),
        meal(vn(2026, 12, 1, 0), [vegDish()]),
        meal(vn(2026, 12, 1, 8), [drink], deleted: true),
        meal(vn(2026, 12, 1, 12), [drink]).copyWith(id: 'edit'),
        meal(vn(2026, 12, 1, 15, 31), [drink]),
        meal(at, [food(category: FoodCategory.dessert, sugar: Level.high)]),
      ],
      at: at,
      excludeId: 'edit',
    );
    expect(result.mealCount, 2);
    expect(result.sugaryDrinks, 0);
    expect(result.sweetFoods, 1);
    expect(result.vegMeals, 1);
  });

  test('Hai món nhiều dầu trong một bữa chỉ tăng một lần, đồ uống không tính rau', () {
    expect(day.highFatMeals, 1);
    expect(day.lowVegMeals, 1);
    expect(day.mainMeals, 1);
    expect(day.proteinMeals, 1);
    expect(day.sugaryDrinks, 2);
    expect(day.menuHint, contains('ít dầu'));
    expect(day.menuHint, contains('rau'));
    expect(day.summary, isNot(contains('Cà phê sữa')));
  });

  test('Không suy diễn mức chưa chọn hoặc độ ngọt của ly đã đổi công thức', () {
    final result = DailyNutrition.fromMeals([
      meal(at, [
        drink.copyWith(confidence: Confidence.low),
        food(veg: Level.medium).copyWith(knownLevels: {}),
        drink.copyWith(
          knownLevels: {},
          serving: const Serving(sugar: SugarChoice.thirty),
        ),
      ]),
    ], at: at);
    expect(result.sweets, 0);
    expect(result.unratedDrinks, 2);
    expect(result.summary, contains('2 đồ uống chưa rõ độ ngọt'));
    expect(day.summary, isNot(contains('chưa rõ')));
    expect(result.vegMeals, 0);
    expect(result.lowVegMeals, 0);
    expect(result.lowProteinMeals, 0);
    expect(result.menuHint, isEmpty);
  });

  test('Cùng ly trà sữa, gợi ý khác theo nhật ký, mục tiêu và thời điểm đặt', () {
    const profile = NutritionProfile();
    final coach = DailyCoach(day, Goal.lessSugar, profile);
    final before = coach.review([drink], planning: true);
    expect(before, contains('2 đồ uống'));
    expect(before, contains('Cà phê sữa'));
    expect(before, contains('30%'));
    expect(coach.review([drink], planning: false), contains('Lần tới'));
    expect(coach.review([drink], planning: false), isNot(contains('30%')));
    final fresh = DailyCoach(empty, Goal.lessSugar, profile).review([drink], planning: true);
    expect(fresh, isNot(contains('30%')));
    expect(fresh, contains('Chưa có bữa'));
    expect(
      DailyCoach(day, Goal.weightLoss, profile).review([drink], planning: true),
      contains('cỡ nhỏ'),
    );
    expect(
      coach.review([drink.copyWith(serving: const Serving(reducedSugar: true))], planning: true),
      isNot(contains('30%')),
    );
    expect(coach.nextMeal.ideas.first, contains('hấp'));
  });

  test('Ưu tiên mục tiêu đã chọn, dùng số đo tùy chọn khi ăn cân bằng', () {
    const gain = NutritionProfile(weightKg: 60, targetWeightKg: 65);
    expect(DailyCoach(empty, Goal.balanced, gain).nextMeal.reason, contains('tăng cân'));
    expect(DailyCoach(empty, Goal.lessSugar, gain).nextMeal.reason, isNot(contains('tăng cân')));
    const active = NutritionProfile(activity: ActivityLevel.high);
    expect(DailyCoach(empty, Goal.balanced, active).nextMeal.reason, contains('vận động'));
  });

  test('Tuần đầu giảm đường dùng thói quen tự khai, không khuyến khích mua thêm', () {
    ChallengeProposal start(int drinks) => ChallengeRules.propose(
      lastWeek: null,
      lastWeekSufficient: false,
      goal: Goal.lessSugar,
      usualSugaryDrinks: drinks,
    );
    expect(start(0), const ChallengeProposal(ChallengeType.maxSugaryDrinks, 0));
    expect(start(1), const ChallengeProposal(ChallengeType.lessSugarOrders, 1));
    expect(start(5), const ChallengeProposal(ChallengeType.lessSugarOrders, 2));
  });
}
