import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/meal_type_rules.dart';

import '../helpers/fixtures.dart';

void main() {
  MealType at(int hour, int minute) => MealTypeRules.defaultFor(vn(2026, 12, 1, hour, minute));

  test('04:00–10:29 là bữa sáng', () {
    expect(at(4, 0), MealType.breakfast);
    expect(at(10, 29), MealType.breakfast);
  });

  test('10:30–14:29 là bữa trưa', () {
    expect(at(10, 30), MealType.lunch);
    expect(at(14, 29), MealType.lunch);
  });

  test('17:00–21:59 là bữa tối', () {
    expect(at(17, 0), MealType.dinner);
    expect(at(21, 59), MealType.dinner);
  });

  test('còn lại là bữa phụ', () {
    expect(at(14, 30), MealType.snack);
    expect(at(22, 0), MealType.snack);
    expect(at(3, 59), MealType.snack);
  });
}
