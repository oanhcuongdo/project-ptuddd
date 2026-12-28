import '../entities/meal_log.dart';

/// Interface lưu trữ nhật ký bữa ăn độc lập với nguồn dữ liệu (Mock/SQLite/Supabase).
abstract interface class MealLogRepository {
  /// Filters by the time the meal was consumed.
  Future<List<MealLog>> getMealLogs({
    required String ownerUid,
    DateTime? startInclusive,
    DateTime? endExclusive,
  });

  Future<MealLog> saveMealLog(MealLog log);

  Future<void> deleteMealLog({
    required String ownerUid,
    required String logId,
  });
}
