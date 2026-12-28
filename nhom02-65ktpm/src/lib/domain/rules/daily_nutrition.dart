import '../entities/meal.dart';
import '../enums.dart';
import 'vn_calendar.dart';

/// Số lượt ghi nhận theo ngày Việt Nam. Không đổi mức ngọt hay phần trăm
/// công thức của quán thành lượng đường thực tế.
class DailyNutrition {
  const DailyNutrition._({
    required this.mealCount,
    required this.sugaryDrinks,
    required this.unratedDrinks,
    required this.sweetFoods,
    required this.highFatMeals,
    required this.mainMeals,
    required this.vegMeals,
    required this.proteinMeals,
    required this.lowVegMeals,
    required this.lowProteinMeals,
    required this.sweetNames,
    required this.byType,
  });

  final int mealCount, sugaryDrinks, unratedDrinks, sweetFoods, highFatMeals;
  final int mainMeals, vegMeals, proteinMeals, lowVegMeals, lowProteinMeals;

  /// Chỉ hiện trên thiết bị, không nối tên món vào prompt.
  final List<String> sweetNames;

  /// Bữa mới nhất của từng loại bữa, dùng cho dãy bữa trong ngày ở Trang chủ.
  final Map<MealType, Meal> byType;

  int get sweets => sugaryDrinks + sweetFoods;

  factory DailyNutrition.fromMeals(
    Iterable<Meal> meals, {
    required DateTime at,
    String? excludeId,
  }) {
    final start = VnCalendar.startOfVnDateUtc(VnCalendar.vnDateOf(at));
    var count = 0, drinks = 0, unrated = 0, desserts = 0, fatty = 0;
    var mains = 0, veg = 0, protein = 0, lowVeg = 0, lowProtein = 0;
    final names = <String>[];
    final byType = <MealType, Meal>{};
    for (final meal in meals) {
      if (meal.isDeleted ||
          (excludeId != null && meal.id == excludeId) ||
          meal.eatenAt.isBefore(start) ||
          meal.eatenAt.isAfter(at) ||
          meal.items.isEmpty) {
        continue;
      }
      count++;
      final latest = byType[meal.mealType];
      if (latest == null || meal.eatenAt.isAfter(latest.eatenAt)) byType[meal.mealType] = meal;
      for (final item in meal.items) {
        if (!item.knows(LevelAttribute.sugar)) {
          if (item.category == FoodCategory.drink) unrated++;
          continue;
        }
        if (item.levels.sugar != Level.high) continue;
        if (item.category == FoodCategory.drink) {
          drinks++;
        } else {
          desserts++;
        }
        final name = item.name.trim();
        if (name.isNotEmpty && name.length <= 32 && names.length < 2) names.add(name);
      }
      if (meal.items.any((i) => i.knows(LevelAttribute.fat) && i.levels.fat == Level.high)) fatty++;
      final foods = meal.items.where((i) => i.category != FoodCategory.drink).toList();
      if (foods.isEmpty) continue;
      bool contains(LevelAttribute a) =>
          foods.any((i) => i.knows(a) && i.levels.of(a) != Level.low);
      bool allLow(LevelAttribute a) =>
          foods.every((i) => i.knows(a) && i.levels.of(a) == Level.low);
      if (contains(LevelAttribute.veg)) veg++;
      if (contains(LevelAttribute.protein)) protein++;
      if (foods.any((i) => i.category == FoodCategory.mainDish)) {
        mains++;
        if (allLow(LevelAttribute.veg)) lowVeg++;
        if (allLow(LevelAttribute.protein)) lowProtein++;
      }
    }
    return DailyNutrition._(
      mealCount: count,
      sugaryDrinks: drinks,
      unratedDrinks: unrated,
      sweetFoods: desserts,
      highFatMeals: fatty,
      mainMeals: mains,
      vegMeals: veg,
      proteinMeals: protein,
      lowVegMeals: lowVeg,
      lowProteinMeals: lowProtein,
      sweetNames: List.unmodifiable(names),
      byType: Map.unmodifiable(byType),
    );
  }

  // Chỉ số tổng hợp. Không có hồ sơ, tên món hay dữ liệu nhập tự do.
  String get summary =>
      'Đã ghi $mealCount bữa, $sugaryDrinks đồ uống và $sweetFoods món ăn '
      'có độ ngọt cao, ${unratedDrinks > 0 ? '$unratedDrinks đồ uống chưa rõ độ ngọt, ' : ''}'
      '$highFatMeals bữa nhiều dầu mỡ, $vegMeals bữa có rau, '
      '$proteinMeals bữa có đạm.';

  String get menuHint => [
    if (sweets > 0) 'Ưu tiên đồ uống không thêm đường hoặc có thể giảm ngọt.',
    if (highFatMeals > 0) 'Ưu tiên món hấp, luộc hoặc ít dầu.',
    if (lowVegMeals > 0) 'Ưu tiên món có rau.',
    if (lowProteinMeals > 0) 'Ưu tiên món có nguồn đạm.',
  ].join(' ');

  /// Chỉ dựa trên món đã ghi. Không cộng món đang xem vào lịch sử.
  String get sweetHistory {
    final data = [
      if (sugaryDrinks > 0) '$sugaryDrinks đồ uống',
      if (sweetFoods > 0) '$sweetFoods món ăn',
    ].join(' và ');
    final names = sweets == sweetNames.length ? ' (${sweetNames.join(', ')})' : '';
    return 'Trong ngày, bạn đã ghi $data có độ ngọt cao$names.';
  }
}
