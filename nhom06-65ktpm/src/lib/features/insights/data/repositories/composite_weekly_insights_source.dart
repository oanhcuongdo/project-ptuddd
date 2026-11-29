import '../../../../core/utils/date_helper.dart';
import '../../../activity/domain/repositories/activity_repository.dart';
import '../../../habits/domain/entities/habit.dart';
import '../../../habits/domain/entities/habit_log.dart';
import '../../../habits/domain/repositories/habit_repository.dart';
import '../../../nutrition/domain/entities/meal_log.dart';
import '../../../nutrition/domain/repositories/meal_log_repository.dart';
import '../../../sleep/domain/repositories/sleep_repository.dart';
import '../../domain/repositories/weekly_insights_source.dart';

/// Adapter kết nối trực tiếp các repository thật của các module đã tích hợp:
/// - `#4`: [HabitRepository]
/// - `#5`: [SleepRepository]
/// - `#8`: [ActivityRepository]
/// - `#11`: [MealLogRepository] (tùy chọn)
class CompositeWeeklyInsightsSource implements WeeklyInsightsSource {
  final HabitRepository habitRepository;
  final SleepRepository sleepRepository;
  final ActivityRepository activityRepository;
  final MealLogRepository? mealLogRepository;

  const CompositeWeeklyInsightsSource({
    required this.habitRepository,
    required this.sleepRepository,
    required this.activityRepository,
    this.mealLogRepository,
  });

  @override
  Future<WeeklyInsightsRawData> loadWeeklyData({
    required String ownerUid,
    required DateTime weekStart,
    required DateTime weekEnd,
    required DateTime referenceDate,
  }) async {
    final endExclusive = DateHelper.shiftDays(weekEnd, 1);
    final (habitData, sleepLogs, sleepWindow, activitySessions, mealLogs) =
        await (
          _loadHabitData(ownerUid, referenceDate),
          // Lấy dư một ngày ở hai đầu để bao gồm giấc ngủ qua nửa đêm.
          sleepRepository.getSleepLogs(
            ownerUid: ownerUid,
            fromDate: DateHelper.shiftDays(weekStart, -1),
            toDate: endExclusive,
          ),
          sleepRepository.getSleepWindow(ownerUid),
          activityRepository.getSessions(
            ownerUid: ownerUid,
            startInclusive: weekStart,
            endExclusive: endExclusive,
            includeRoute: false,
          ),
          mealLogRepository?.getMealLogs(
            ownerUid: ownerUid,
            startInclusive: weekStart,
            endExclusive: endExclusive,
          ) ?? Future.value(const <MealLog>[]),
        ).wait;

    return WeeklyInsightsRawData(
      habits: habitData.habits,
      habitLogs: habitData.logs,
      activitySessions: activitySessions,
      sleepLogs: sleepLogs,
      sleepWindow: sleepWindow,
      mealLogs: mealLogs,
    );
  }

  Future<({List<Habit> habits, List<HabitLog> logs})> _loadHabitData(
    String ownerUid,
    DateTime referenceDate,
  ) async {
    final habits = await habitRepository.getHabits(ownerUid: ownerUid);
    // Giữ lịch sử trước tuần đang xem để tính chuỗi xuyên tuần.
    final histories = await habitRepository.getHabitHistories(
      habits,
      through: referenceDate,
    );
    return (habits: habits, logs: histories.expand((logs) => logs).toList());
  }
}
