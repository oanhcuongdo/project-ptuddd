import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/challenge.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/challenge_rules.dart';
import 'package:nutritrack_ai/domain/rules/weekly_stats.dart';

void main() {
  final lastWeek = DateTime.utc(2026, 11, 23);

  WeeklyStats stats({int total = 14, int sugary = 0, int lessSugar = 0, int veg = 10, int friedMeals = 0}) =>
      WeeklyStats(
        weekStart: lastWeek,
        totalMeals: total,
        sugaryDrinks: sugary,
        lessSugarDrinks: lessSugar,
        mealsWithVeg: veg,
        friedMeals: friedMeals,
        loggedDays: 6,
      );

  group('propose', () {
    test('tuần trước chưa đủ dữ liệu -> thử thách mặc định nhẹ (5 bữa có rau)', () {
      final p = ChallengeRules.propose(
          lastWeek: stats(sugary: 9), lastWeekSufficient: false, goal: Goal.weightLoss);
      expect(p, ChallengeRules.defaultProposal);
      expect(p, const ChallengeProposal(ChallengeType.vegMeals, 5));
    });

    test('5 đồ uống nhiều đường -> tối đa 3 ly (5 - 2)', () {
      final p = ChallengeRules.propose(
          lastWeek: stats(sugary: 5), lastWeekSufficient: true, goal: Goal.weightLoss);
      expect(p, const ChallengeProposal(ChallengeType.maxSugaryDrinks, 3));
    });

    test('mục tiêu cân bằng ưu tiên thử thách rau khi ít rau', () {
      final p = ChallengeRules.propose(
          lastWeek: stats(sugary: 5, veg: 4), lastWeekSufficient: true, goal: Goal.balanced);
      expect(p.type, ChallengeType.vegMeals);
      expect(p.target, 6); // 4 + 2
    });

    test('nhiều bữa dầu mỡ -> tối đa (n - 2) bữa', () {
      final p = ChallengeRules.propose(
          lastWeek: stats(friedMeals: 6), lastWeekSufficient: true, goal: Goal.weightLoss);
      expect(p, const ChallengeProposal(ChallengeType.maxFriedMeals, 4));
    });

    test('target không bao giờ âm', () {
      final p = ChallengeRules.propose(
          lastWeek: stats(sugary: 3), lastWeekSufficient: true, goal: Goal.lessSugar);
      expect(p.target, greaterThanOrEqualTo(0));
    });
  });

  group('evaluate', () {
    test('loại tối đa: progress <= target -> completed', () {
      expect(ChallengeRules.evaluate(ChallengeType.maxSugaryDrinks, 3, 3), ChallengeStatus.completed);
      expect(ChallengeRules.evaluate(ChallengeType.maxFriedMeals, 2, 0), ChallengeStatus.completed);
    });

    test('loại tối đa: progress > target -> failed', () {
      expect(ChallengeRules.evaluate(ChallengeType.maxSugaryDrinks, 3, 4), ChallengeStatus.failed);
    });

    test('loại tối thiểu: progress >= target -> completed', () {
      expect(ChallengeRules.evaluate(ChallengeType.vegMeals, 5, 5), ChallengeStatus.completed);
      expect(ChallengeRules.evaluate(ChallengeType.lessSugarOrders, 2, 3), ChallengeStatus.completed);
    });

    test('loại tối thiểu: progress < target -> failed', () {
      expect(ChallengeRules.evaluate(ChallengeType.vegMeals, 5, 4), ChallengeStatus.failed);
    });
  });

  test('outcome: chưa kết luận khi các ly chưa rõ độ ngọt có thể làm vượt mục tiêu', () {
    WeeklyStats drinks(int sugary, int unrated) =>
        WeeklyStats(weekStart: lastWeek, sugaryDrinks: sugary, unratedDrinks: unrated);
    ChallengeStatus? result(WeeklyStats s) =>
        ChallengeRules.outcome(ChallengeType.maxSugaryDrinks, 3, s);
    expect(result(drinks(0, 7)), isNull);
    expect(result(drinks(1, 2)), ChallengeStatus.completed);
    expect(result(drinks(4, 1)), ChallengeStatus.failed);
    expect(
      ChallengeRules.outcome(ChallengeType.maxFriedMeals, 3, drinks(0, 7)),
      ChallengeStatus.completed,
    );
  });

  test('progressFor đếm đúng chỉ số theo loại thử thách', () {
    final s = stats(sugary: 2, lessSugar: 3, veg: 7, friedMeals: 1);
    expect(ChallengeRules.progressFor(ChallengeType.maxSugaryDrinks, s), 2);
    expect(ChallengeRules.progressFor(ChallengeType.lessSugarOrders, s), 3);
    expect(ChallengeRules.progressFor(ChallengeType.vegMeals, s), 7);
    expect(ChallengeRules.progressFor(ChallengeType.maxFriedMeals, s), 1);
  });

  group('streak', () {
    Challenge c(String week, ChallengeStatus status) =>
        Challenge(type: ChallengeType.vegMeals, weekStart: week, target: 5, status: status);

    test('đếm các tuần hoàn thành liên tiếp gần nhất, tuần hiện tại đang chạy không làm đứt chuỗi', () {
      final list = [
        c('2026-11-30', ChallengeStatus.active),
        c('2026-11-23', ChallengeStatus.completed),
        c('2026-11-16', ChallengeStatus.completed),
        c('2026-11-02', ChallengeStatus.completed), // cách 1 tuần -> không tính
      ];
      expect(ChallengeRules.streak(list, currentWeekStart: '2026-11-30'), 2);
    });

    test('tuần thất bại làm đứt chuỗi', () {
      final list = [
        c('2026-11-23', ChallengeStatus.completed),
        c('2026-11-16', ChallengeStatus.failed),
        c('2026-11-09', ChallengeStatus.completed),
      ];
      expect(ChallengeRules.streak(list, currentWeekStart: '2026-11-30'), 1);
    });

    test('không có tuần hoàn thành -> 0', () {
      expect(ChallengeRules.streak(const [], currentWeekStart: '2026-11-30'), 0);
    });
  });
}
