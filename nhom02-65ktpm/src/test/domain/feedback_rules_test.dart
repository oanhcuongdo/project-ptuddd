import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/rules/feedback_rules.dart';
import 'package:nutritrack_ai/domain/rules/weekly_stats.dart';

void main() {
  final week = DateTime.utc(2026, 11, 30);

  WeeklyStats stats({
    int total = 10,
    int sugary = 0,
    int unrated = 0,
    int veg = 6,
    int highFat = 0,
  }) =>
      WeeklyStats(
        weekStart: week,
        totalMeals: total,
        sugaryDrinks: sugary,
        unratedDrinks: unrated,
        mealsWithVeg: veg,
        highFatItems: highFat,
        loggedDays: 5,
      );

  List<FeedbackCode> codes(List<WeeklyFeedback> list) => list.map((f) => f.code).toList();

  test('tuần này chưa đủ dữ liệu -> không có nhận xét', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 3),
      currentSufficient: false,
      previous: stats(sugary: 5),
      previousSufficient: true,
    );
    expect(result, isEmpty);
  });

  test('đồ uống nhiều đường giảm so với tuần trước -> khen', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 3),
      currentSufficient: true,
      previous: stats(sugary: 5),
      previousSufficient: true,
    );
    expect(result.first.code, FeedbackCode.sugaryDrinksDown);
    expect(result.first.current, 3);
    expect(result.first.previous, 5);
  });

  test('đồ uống nhiều đường tăng -> gợi ý nhẹ nhàng', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 4),
      currentSufficient: true,
      previous: stats(sugary: 2),
      previousSufficient: true,
    );
    expect(result.first.code, FeedbackCode.sugaryDrinksUp);
  });

  test('tuần trước không đủ dữ liệu -> không so sánh', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 4),
      currentSufficient: true,
      previous: stats(sugary: 1),
      previousSufficient: false,
    );
    expect(codes(result), isNot(contains(FeedbackCode.sugaryDrinksUp)));
    expect(codes(result), isNot(contains(FeedbackCode.sugaryDrinksDown)));
  });

  test('còn ly chưa rõ độ ngọt -> không khen giảm hoặc không có đồ ngọt', () {
    List<FeedbackCode> compare(WeeklyStats current, WeeklyStats previous) => codes(
          FeedbackRules.build(
            current: current,
            currentSufficient: true,
            previous: previous,
            previousSufficient: true,
          ),
        );
    expect(compare(stats(unrated: 7), stats(sugary: 5)), [FeedbackCode.keepGoing]);
    expect(compare(stats(unrated: 1), stats()), [FeedbackCode.keepGoing]);
    // Tuần trước có thể đã uống nhiều hơn số ghi nhận -> chưa chắc là tăng.
    expect(compare(stats(sugary: 3), stats(sugary: 2, unrated: 2)), [FeedbackCode.keepGoing]);
    expect(compare(stats(sugary: 5), stats(sugary: 2, unrated: 2)), [FeedbackCode.sugaryDrinksUp]);
  });

  test('tỷ lệ bữa có rau < 50% -> gợi ý thêm rau', () {
    final result = FeedbackRules.build(current: stats(veg: 4), currentSufficient: true);
    expect(codes(result), contains(FeedbackCode.lowVeg));
  });

  test('tỷ lệ bữa có rau >= 70% -> khen', () {
    final result = FeedbackRules.build(current: stats(veg: 8), currentSufficient: true);
    expect(codes(result), contains(FeedbackCode.goodVeg));
  });

  test('món nhiều dầu mỡ >= 5 -> gợi ý luộc/hấp', () {
    final result = FeedbackRules.build(current: stats(highFat: 5), currentSufficient: true);
    expect(codes(result), contains(FeedbackCode.manyFried));
  });

  test('tối đa 3 câu', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 0, veg: 2, highFat: 7),
      currentSufficient: true,
      previous: stats(sugary: 0),
      previousSufficient: true,
    );
    expect(result.length, lessThanOrEqualTo(3));
  });

  test('không có gì đặc biệt -> câu động viên', () {
    final result = FeedbackRules.build(
      current: stats(sugary: 1, veg: 6),
      currentSufficient: true,
    );
    expect(codes(result), [FeedbackCode.keepGoing]);
  });
}
