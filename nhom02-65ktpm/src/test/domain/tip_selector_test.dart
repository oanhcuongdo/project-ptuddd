import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/nutrition_levels.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/tip_selector.dart';

import '../helpers/fixtures.dart';

void main() {
  const sweetDrink = NutritionLevels(sugar: Level.high);
  const plain = NutritionLevels(sugar: Level.low);

  final lessSugar = tip('less_sugar_drink',
      appliesTo: {'category': ['drink'], 'sugar_level': ['high', 'medium']}, priority: 10);
  final skipTopping = tip('skip_topping',
      appliesTo: {'category': ['drink'], 'sugar_level': ['high']}, priority: 8);
  final water = tip('water_instead_of_soda',
      appliesTo: {'category': ['drink']}, priority: 5, goals: [Goal.lessSugar]);
  final addVeg = tip('add_vegetables', appliesTo: {'category': ['main_dish']}, priority: 9);
  final general = tip('carry_water_bottle', priority: 1);
  final inactive = tip('old_tip', appliesTo: {'category': ['drink']}, priority: 99, active: false);
  final library = [lessSugar, skipTopping, water, addVeg, general, inactive];
  final byCode = {for (final t in library) t.code: t};

  group('matches (AND giữa các khóa, OR trong mảng)', () {
    test('khớp khi mọi khóa đều thỏa', () {
      expect(TipSelector.matches(lessSugar, FoodCategory.drink, sweetDrink), isTrue);
      expect(TipSelector.matches(lessSugar, FoodCategory.drink,
          const NutritionLevels(sugar: Level.medium)), isTrue);
    });

    test('không khớp khi một khóa sai', () {
      expect(TipSelector.matches(lessSugar, FoodCategory.drink, plain), isFalse);
      expect(TipSelector.matches(lessSugar, FoodCategory.mainDish, sweetDrink), isFalse);
    });

    test('applies_to rỗng áp dụng cho mọi món', () {
      expect(TipSelector.matches(general, FoodCategory.dessert, plain), isTrue);
    });

    test('khóa lạ -> không khớp', () {
      final weird = tip('weird', appliesTo: {'spicy_level': ['high']});
      expect(TipSelector.matches(weird, FoodCategory.drink, sweetDrink), isFalse);
    });
  });

  group('select', () {
    test('lọc theo mục tiêu + applies_to, ưu tiên cao trước, tối đa 3', () {
      final result = TipSelector.select(
        tips: library,
        goal: Goal.weightLoss,
        category: FoodCategory.drink,
        levels: sweetDrink,
      );
      expect(result.map((t) => t.code), ['less_sugar_drink', 'skip_topping', 'carry_water_bottle']);
    });

    test('bỏ tip không thuộc mục tiêu và tip đã tắt', () {
      final result = TipSelector.select(
        tips: library,
        goal: Goal.balanced,
        category: FoodCategory.drink,
        levels: sweetDrink,
        max: 10,
      );
      expect(result.map((t) => t.code), isNot(contains('water_instead_of_soda')));
      expect(result.map((t) => t.code), isNot(contains('old_tip')));
    });
  });

  group('resolve (kết hợp mã AI với thư viện)', () {
    test('bỏ mã lạ và mã đã tắt, giữ thứ tự AI chọn', () {
      final result = TipSelector.resolve(
        aiCodes: ['skip_topping', 'made_up_code', 'old_tip', 'less_sugar_drink'],
        library: byCode,
        goal: Goal.weightLoss,
        category: FoodCategory.drink,
        levels: sweetDrink,
      );
      expect(result.map((t) => t.code), ['skip_topping', 'less_sugar_drink']);
    });

    test('AI không chọn mã nào -> bổ sung đúng 1 tip theo quy tắc', () {
      final result = TipSelector.resolve(
        aiCodes: const [],
        library: byCode,
        goal: Goal.weightLoss,
        category: FoodCategory.drink,
        levels: sweetDrink,
      );
      expect(result.map((t) => t.code), ['less_sugar_drink']);
    });

    test('tổng không quá 3 tip và không trùng', () {
      final result = TipSelector.resolve(
        aiCodes: ['less_sugar_drink', 'less_sugar_drink', 'skip_topping', 'add_vegetables', 'carry_water_bottle'],
        library: byCode,
        goal: Goal.weightLoss,
        category: FoodCategory.drink,
        levels: sweetDrink,
      );
      expect(result.length, 3);
      expect(result.map((t) => t.code).toSet().length, 3);
    });
  });

  test('forGoal chỉ trả tip đang bật của mục tiêu, sắp theo priority', () {
    final result = TipSelector.forGoal(library, Goal.lessSugar);
    expect(result.first.code, 'less_sugar_drink');
    expect(result.any((t) => t.code == 'old_tip'), isFalse);
  });
}
