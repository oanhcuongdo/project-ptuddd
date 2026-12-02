import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutritrack_ai/core/result.dart';
import 'package:nutritrack_ai/core/strings/diary_strings.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/presentation/utils/formatters.dart';

void main() {
  group('Result & AppFailure', () {
    test('Ok trả về isOk = true và đúng valueOrNull', () {
      const result = Ok<int>(42);
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, 42);
    });

    test('Err trả về isOk = false và valueOrNull = null', () {
      const failure = AppFailure(FailureType.network, 'Mất mạng');
      const result = Err<int>(failure);
      expect(result.isOk, isFalse);
      expect(result.valueOrNull, isNull);
      expect(failure.toString(), contains('FailureType.network'));
    });
  });

  group('WireEnum parsing', () {
    test('parseWire chuẩn hóa khoảng trắng và chữ hoa/thường', () {
      expect(parseWire(Goal.values, ' Weight_Loss ', Goal.balanced), Goal.weightLoss);
      expect(parseWire(Goal.values, 'unknown', Goal.balanced), Goal.balanced);
      expect(tryParseWire(Level.values, 123), isNull);
    });
  });

  group('Formatters', () {
    setUpAll(() async {
      await initializeDateFormatting('vi_VN');
    });

    test('time và dateTime chuyển đúng sang giờ Việt Nam (UTC+7)', () {
      // 00:30 UTC = 07:30 giờ VN
      final instant = DateTime.utc(2026, 11, 30, 0, 30);
      expect(Formatters.time(instant), '07:30');
      expect(Formatters.dateTime(instant), '30/11 07:30');
    });

    test('shortDate và dayLabel hiển thị Hôm nay / Hôm qua / Thứ ngày', () {
      final nowUtc = DateTime.utc(2026, 11, 30, 5, 0); // 12:00 VN 30/11
      expect(Formatters.shortDate(DateTime.utc(2026, 11, 30)), '30/11');
      expect(Formatters.dayLabel(DateTime.utc(2026, 11, 30), now: nowUtc), DiaryStrings.today);
      expect(Formatters.dayLabel(DateTime.utc(2026, 11, 29), now: nowUtc), DiaryStrings.yesterday);
      expect(Formatters.dayLabel(DateTime.utc(2026, 11, 27), now: nowUtc), 'Thứ Sáu, 27/11');
    });
  });
}
