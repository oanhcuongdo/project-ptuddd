import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/weekly_stats.dart';

import '../helpers/fixtures.dart';

void main() {
  final week = DateTime.utc(2026, 11, 30); // thứ Hai
  final previousWeek = DateTime.utc(2026, 11, 23);

  group('WeeklyStats.compute – định nghĩa đếm (mục 7.1)', () {
    final meals = [
      // Đồ uống nhiều đường
      meal(vn(2026, 11, 30, 9), [sugaryDrink()]),
      // Món nhiều dầu mỡ + có rau (vừa) + nhiều tinh bột
      meal(vn(2026, 12, 1, 12), [
        food(name: 'Cơm gà chiên', fat: Level.high, veg: Level.medium, carb: Level.high),
      ]),
      // Đồ uống vừa đường + món không rau
      meal(vn(2026, 12, 2, 19), [
        food(name: 'Trà đào', category: FoodCategory.drink, sugar: Level.medium),
        food(name: 'Bánh mì', carb: Level.medium),
      ]),
      // Đã xóa mềm -> bỏ qua
      meal(vn(2026, 12, 3, 9), [sugaryDrink()], deleted: true),
    ];

    final stats = WeeklyStats.compute(meals, week);

    test('chỉ đếm bữa chưa xóa', () => expect(stats.totalMeals, 3));
    test('đồ uống nhiều đường = drink + sugar high', () => expect(stats.sugaryDrinks, 1));
    test('độ ngọt vừa không phải là xác nhận gọi giảm đường', () => expect(stats.lessSugarDrinks, 0));
    test('món nhiều dầu mỡ = item fat high', () => expect(stats.highFatItems, 1));
    test('bữa nhiều dầu mỡ', () => expect(stats.friedMeals, 1));
    test('bữa có rau = có item veg medium/high', () => expect(stats.mealsWithVeg, 1));
    // Trà sữa (có trân châu) và cơm gà đều có carb high.
    test('bữa nhiều tinh bột = có item carb high', () => expect(stats.highCarbMeals, 2));
    test('số ngày có ghi nhận', () => expect(stats.loggedDays, 3));
    test('số bữa theo ngày (T2..CN)', () => expect(stats.mealsPerDay, [1, 1, 1, 0, 0, 0, 0]));
  });

  test('Chỉ tính yêu cầu giảm đường đã xác nhận, độc lập với độ ngọt', () {
    final stats = WeeklyStats.compute([
      meal(vn(2026, 11, 30), [
        food(name: 'Nước lọc', category: FoodCategory.drink, veg: Level.medium),
        sugaryDrink().copyWith(
          serving: const Serving(sugar: SugarChoice.thirty),
          knownLevels: {},
        ),
        sugaryDrink().copyWith(serving: const Serving(reducedSugar: true)),
      ]),
    ], week);
    expect(stats.lessSugarDrinks, 2);
    expect(stats.sugaryDrinks, 1);
    expect(stats.unratedDrinks, 1);
    expect(stats.mealsWithVeg, 0);
  });

  test('Đồ uống chưa rõ độ ngọt được đếm riêng, món ăn thì không', () {
    final stats = WeeklyStats.compute([
      meal(vn(2026, 11, 30), [
        sugaryDrink().copyWith(confidence: Confidence.low),
        sugaryDrink().copyWith(knownLevels: {}),
        food().copyWith(knownLevels: {}),
        food(category: FoodCategory.drink),
      ]),
    ], week);
    expect(stats.unratedDrinks, 2);
    expect(stats.sugaryDrinks, 0);
  });

  test('Mức chưa xác nhận không làm tăng số liệu thống kê', () {
    final unknown = food(fat: Level.high, carb: Level.high, veg: Level.medium);
    final stats = WeeklyStats.compute([
      meal(vn(2026, 11, 30), [
        unknown.copyWith(confidence: Confidence.low),
        unknown.copyWith(knownLevels: {}),
      ]),
    ], week);
    expect(stats.highFatItems, 0);
    expect(stats.friedMeals, 0);
    expect(stats.highCarbMeals, 0);
    expect(stats.mealsWithVeg, 0);
  });

  group('WeeklyStats.compute – ranh giới tuần theo giờ Việt Nam', () {
    // 00:30 thứ Hai 30/11 giờ VN = 17:30 Chủ nhật 29/11 UTC -> tuần MỚI.
    final mondayEarly = meal(DateTime.utc(2026, 11, 29, 17, 30), [sugaryDrink()]);
    // 23:59 Chủ nhật 29/11 giờ VN = 16:59 UTC -> tuần CŨ.
    final sundayLate = meal(DateTime.utc(2026, 11, 29, 16, 59), [sugaryDrink(), sugaryDrink()]);

    test('bữa 00:30 thứ Hai (giờ VN) thuộc tuần mới', () {
      final stats = WeeklyStats.compute([mondayEarly, sundayLate], week);
      expect(stats.totalMeals, 1);
      expect(stats.sugaryDrinks, 1);
      expect(stats.mealsPerDay.first, 1);
    });

    test('bữa 23:59 Chủ nhật (giờ VN) thuộc tuần trước', () {
      final stats = WeeklyStats.compute([mondayEarly, sundayLate], previousWeek);
      expect(stats.totalMeals, 1);
      expect(stats.sugaryDrinks, 2);
      expect(stats.mealsPerDay.last, 1);
    });
  });

  test('hai bữa khác ngày UTC nhưng cùng ngày giờ VN chỉ tính 1 ngày', () {
    final stats = WeeklyStats.compute([
      meal(vn(2026, 12, 1, 6, 30), [vegDish()]), // 23:30 UTC ngày 30/11
      meal(vn(2026, 12, 1, 20), [vegDish()]),
    ], week);
    expect(stats.loggedDays, 1);
    expect(stats.vegRatio, 1);
  });

  test('tuần không có bữa nào', () {
    final stats = WeeklyStats.compute(const [], week);
    expect(stats.totalMeals, 0);
    expect(stats.vegRatio, 0);
  });
}
