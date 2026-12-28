import '../core/constants/app_config.dart';
import '../domain/entities/favorite_food.dart';
import '../domain/entities/meal.dart';
import '../domain/repositories/favorite_repository.dart';
import '../domain/repositories/meal_repository.dart';
import '../domain/rules/daily_nutrition.dart';
import '../domain/rules/vn_calendar.dart';
import 'session_service.dart';

/// Các truy vấn đọc nhật ký cho giao diện (realtime bằng Stream).
class MealQueries {
  MealQueries(this._meals, this._favorites, this._session);

  final MealRepository _meals;
  final FavoriteRepository _favorites;
  final SessionService _session;

  /// Bữa ăn của một ngày (theo lịch Việt Nam).
  Stream<List<Meal>> watchDay(DateTime vnDate) {
    final range = VnCalendar.dayRangeUtc(vnDate);
    return _meals.watchMealsBetween(_session.uid, range.start, range.end);
  }

  /// Chụp nhanh bối cảnh tại thời điểm quét. Nếu nhật ký chưa sẵn sàng,
  /// AI vẫn có thể gợi ý theo mục tiêu. Timeout trên stream để .first
  /// hủy đăng ký cả khi không nhận được bản ghi nào từ Firestore.
  Future<DailyNutrition?> dailyContext({DateTime? now}) async {
    final at = (now ?? DateTime.now()).toUtc();
    final uid = _session.user?.uid;
    if (uid == null) return null;
    try {
      final meals = await watchDay(VnCalendar.vnDateOf(at))
          .timeout(const Duration(seconds: 2))
          .first;
      if (_session.user?.uid != uid) return null;
      return DailyNutrition.fromMeals(meals, at: at);
    } on Exception {
      return null;
    } on StateError {
      // Có thể đăng xuất khi luồng chưa kịp trả dữ liệu.
      return null;
    }
  }

  /// Bữa ăn trong khoảng [startUtc, endUtc).
  Stream<List<Meal>> watchBetween(DateTime startUtc, DateTime endUtc) =>
      _meals.watchMealsBetween(_session.uid, startUtc, endUtc);

  Stream<List<Meal>> watchRecent({int limit = 3}) =>
      _meals.watchRecentMeals(_session.uid, limit: limit);

  Stream<List<FavoriteFood>> watchFavorites() =>
      _favorites.watchFavorites(_session.uid, limit: AppConfig.relogListLimit);
}
