import 'package:nutritrack_ai/domain/entities/food_item.dart';
import 'package:nutritrack_ai/domain/entities/meal.dart';
import 'package:nutritrack_ai/domain/entities/nutrition_levels.dart';
import 'package:nutritrack_ai/domain/entities/tip.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/vn_calendar.dart';

/// Thời điểm UTC tương ứng giờ Việt Nam [hour]:[minute] ngày [y]-[m]-[d].
DateTime vn(int y, int m, int d, [int hour = 12, int minute = 0]) =>
    VnCalendar.combineVn(DateTime.utc(y, m, d), hour, minute);

FoodItem food({
  String name = 'Món thử',
  FoodCategory category = FoodCategory.mainDish,
  Level sugar = Level.low,
  Level fat = Level.low,
  Level carb = Level.low,
  Level veg = Level.low,
  Level protein = Level.medium,
  Level energy = Level.medium,
}) {
  return FoodItem(
    name: name,
    category: category,
    levels: NutritionLevels(
      sugar: sugar,
      fat: fat,
      carb: carb,
      veg: veg,
      protein: protein,
      energy: energy,
    ),
  );
}

Meal meal(DateTime eatenAtUtc, List<FoodItem> items,
    {bool deleted = false, MealType type = MealType.lunch}) {
  return Meal(
    id: 'm_${eatenAtUtc.millisecondsSinceEpoch}',
    eatenAt: eatenAtUtc,
    mealType: type,
    inputMethod: InputMethod.manual,
    items: items,
    isDeleted: deleted,
  );
}

/// Đồ uống nhiều đường (ví dụ trà sữa).
FoodItem sugaryDrink() =>
    food(name: 'Trà sữa', category: FoodCategory.drink, sugar: Level.high, carb: Level.high);

/// Món có rau.
FoodItem vegDish() => food(name: 'Rau luộc', veg: Level.high);

Tip tip(
  String code, {
  List<Goal> goals = const [Goal.weightLoss, Goal.balanced, Goal.lessSugar],
  Map<String, List<String>> appliesTo = const {},
  int priority = 0,
  bool active = true,
}) {
  return Tip(
    code: code,
    title: 'Tiêu đề $code',
    content: 'Nội dung $code',
    goals: goals,
    appliesTo: appliesTo,
    priority: priority,
    active: active,
  );
}
