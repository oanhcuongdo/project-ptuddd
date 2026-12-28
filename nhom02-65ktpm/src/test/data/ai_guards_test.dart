import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/application/reschedule_reminders.dart';
import 'package:nutritrack_ai/core/result.dart';
import 'package:nutritrack_ai/data/ai/gemini_client.dart';
import 'package:nutritrack_ai/data/ai/rate_limiter.dart';

void main() {
  group('RateLimiter (tối đa 6 lần/phút)', () {
    test('cho phép 6 lần, chặn lần thứ 7, mở lại sau 1 phút', () {
      var now = DateTime(2026, 12, 1, 12);
      final limiter = RateLimiter(maxCalls: 6, clock: () => now);
      for (var i = 0; i < 6; i++) {
        expect(limiter.tryAcquire(), isTrue);
      }
      expect(limiter.tryAcquire(), isFalse);
      now = now.add(const Duration(seconds: 61));
      expect(limiter.tryAcquire(), isTrue);
    });
  });

  group('GeminiClient.mapError', () {
    test('lỗi App Check / 403 -> appCheck', () {
      expect(GeminiClient.mapError(Exception('403 Firebase App Check token is invalid')).type,
          FailureType.appCheck);
    });

    test('429 / RESOURCE_EXHAUSTED -> quotaExceeded', () {
      expect(GeminiClient.mapError(Exception('RESOURCE_EXHAUSTED (429)')).type,
          FailureType.quotaExceeded);
    });

    test('mất mạng -> network', () {
      expect(
          GeminiClient.mapError(Exception('ClientException with SocketException: Failed host lookup'))
              .type,
          FailureType.network);
    });

    test('lỗi lạ -> unknown, luôn có thông điệp thân thiện', () {
      final failure = GeminiClient.mapError(Exception('something odd'));
      expect(failure.type, FailureType.unknown);
      expect(failure.message, isNotEmpty);
    });
  });

  group('RescheduleReminders.parseTime', () {
    test('đọc đúng HH:mm', () {
      expect(RescheduleReminders.parseTime('07:30'), (hour: 7, minute: 30));
      expect(RescheduleReminders.parseTime('7:05'), (hour: 7, minute: 5));
    });

    test('sai định dạng -> null', () {
      expect(RescheduleReminders.parseTime('24:00'), isNull);
      expect(RescheduleReminders.parseTime('12:60'), isNull);
      expect(RescheduleReminders.parseTime('abc'), isNull);
    });
  });
}
