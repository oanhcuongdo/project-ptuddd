import '../../domain/enums.dart';
import '../../domain/rules/daily_nutrition.dart';

/// Chuỗi của Trang chủ.
class HomeStrings {
  HomeStrings._();

  static String unratedDrinks(int n) => '$n đồ uống chưa rõ độ ngọt';

  static String greeting(String name) => name.isEmpty ? 'Xin chào' : 'Chào $name';
  static String goalLine(String goal) => 'Mục tiêu: $goal';
  static const today = 'Hôm nay';

  /// Tiêu đề của "Bát hôm nay". Chỉ nói "chưa có" khi mọi bữa chính đã được đánh giá.
  static String bowlTitle(DailyNutrition day) {
    if (day.mealCount == 0) return 'Bát hôm nay còn trống';
    if (day.vegMeals == 0 && day.lowVegMeals > 0) return 'Bát hôm nay chưa có rau';
    if (day.proteinMeals == 0 && day.lowProteinMeals > 0) return 'Bát hôm nay chưa có đạm';
    if (day.vegMeals > 0 && day.proteinMeals > 0) return 'Bát hôm nay có rau, có đạm';
    return 'Bát hôm nay đang đầy dần';
  }

  static String bowlSubtitle(DailyNutrition day) {
    if (day.mealCount == 0) return 'Ghi bữa đầu tiên để bát đầy dần nhé.';
    if (day.vegMeals == 0 && day.lowVegMeals > 0) return 'Bữa tới thêm đĩa rau nhé.';
    if (day.proteinMeals == 0 && day.lowProteinMeals > 0) {
      return 'Bữa tới thêm trứng, cá hoặc đậu nhé.';
    }
    if (day.vegMeals > 0 && day.proteinMeals > 0) return 'Cứ giữ nhịp này nhé.';
    return 'Bạn đã ghi ${day.mealCount} bữa.';
  }

  static const nextMeal = 'Bữa tới thử';
  static const shuffle = 'Đổi món';
  static const scanMenu = 'Quét thực đơn';
  static const why = 'Vì sao gợi ý món này?';
  static String sugaryDrinks(int n) => '$n đồ uống ngọt';
  static String sweetFoods(int n) => '$n món ngọt';
  static String fattyMeals(int n) => '$n bữa nhiều dầu';
  static String vegMeals(int n) => '$n bữa có rau';
  static String proteinMeals(int n) => '$n bữa có đạm';
  static String slot(MealType type) => switch (type) {
        MealType.breakfast => 'Sáng',
        MealType.lunch => 'Trưa',
        MealType.dinner => 'Tối',
        MealType.snack => 'Bữa phụ',
      };
  static String addMeal(MealType type) => 'Ghi ${slot(type).toLowerCase()}';
  static const mealsToday = 'Bữa đã ghi';
  static const sugaryDrinksToday = 'Đồ uống nhiều đường';
  static const vegMealsToday = 'Bữa có rau';
  static const recentMeals = 'Bữa gần đây';
  static const seeDiary = 'Xem nhật ký';
  static const noMealsYet = 'Chưa có bữa nào';
  static const noMealsHint = 'Nhấn nút Ghi bữa ở giữa để ghi bữa đầu tiên nhé.';
  static const scanFirst = 'Ghi bữa đầu tiên';
  static const relogShortcut = 'Ăn lại';
  static const seeAll = 'Xem tất cả';
}
