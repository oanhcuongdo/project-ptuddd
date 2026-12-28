import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/rules/data_sufficiency.dart';
import 'package:nutritrack_ai/domain/rules/weekly_stats.dart';

import '../helpers/fixtures.dart';

void main() {
  final week = DateTime.utc(2026, 11, 30);

  WeeklyStats statsWithDays(int days) => WeeklyStats.compute([
        for (var i = 0; i < days; i++) meal(vn(2026, 11, 30 + i, 12), [vegDish()]),
      ], week);

  test('3 ngày có ghi nhận -> chưa đủ dữ liệu', () {
    expect(DataSufficiency.isSufficient(statsWithDays(3)), isFalse);
  });

  test('4 ngày có ghi nhận -> đủ dữ liệu', () {
    expect(DataSufficiency.isSufficient(statsWithDays(4)), isTrue);
  });

  test('nhiều bữa trong cùng 1 ngày vẫn chỉ tính 1 ngày', () {
    final stats = WeeklyStats.compute([
      for (var h = 7; h < 22; h += 3) meal(vn(2026, 12, 1, h), [vegDish()]),
    ], week);
    expect(stats.loggedDays, 1);
    expect(DataSufficiency.isSufficient(stats), isFalse);
  });
}
