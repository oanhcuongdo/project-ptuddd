import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/rules/vn_calendar.dart';

void main() {
  group('VnCalendar', () {
    test('00:30 thứ Hai giờ VN (17:30 Chủ nhật UTC) thuộc tuần mới', () {
      final instant = DateTime.utc(2026, 11, 29, 17, 30); // = 30/11 00:30 VN
      expect(VnCalendar.vnDateOf(instant), DateTime.utc(2026, 11, 30));
      expect(VnCalendar.weekStartOf(instant), DateTime.utc(2026, 11, 30));
    });

    test('23:59 Chủ nhật giờ VN vẫn thuộc tuần cũ', () {
      final instant = DateTime.utc(2026, 11, 29, 16, 59); // = 29/11 23:59 VN
      expect(VnCalendar.weekStartOf(instant), DateTime.utc(2026, 11, 23));
    });

    test('weekRangeUtc bắt đầu 00:00 thứ Hai VN và dài 7 ngày', () {
      final range = VnCalendar.weekRangeUtc(DateTime.utc(2026, 11, 30));
      expect(range.start, DateTime.utc(2026, 11, 29, 17));
      expect(range.end, DateTime.utc(2026, 12, 6, 17));
    });

    test('dateKey / parseDateKey là phép biến đổi ngược nhau', () {
      final date = DateTime.utc(2026, 12, 7);
      expect(VnCalendar.dateKey(date), '2026-12-07');
      expect(VnCalendar.parseDateKey('2026-12-07'), date);
    });

    test('combineVn ghép ngày + giờ Việt Nam thành UTC', () {
      expect(VnCalendar.combineVn(DateTime.utc(2026, 12, 1), 7, 30),
          DateTime.utc(2026, 12, 1, 0, 30));
    });
  });
}
