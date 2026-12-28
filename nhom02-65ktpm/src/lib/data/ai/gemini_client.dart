import 'dart:async';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/app_config.dart';
import '../../core/result.dart';
import '../../core/strings/scan_strings.dart';
import 'rate_limiter.dart';

/// Gọi Gemini qua Firebase AI Logic (provider: Gemini Developer API, gói Spark).
///
/// Nhiệm vụ: giới hạn tần suất, đặt timeout, yêu cầu trả JSON theo schema,
/// và đổi mọi lỗi thành [AppFailure] thân thiện. KHÔNG bao giờ ném lỗi lên UI.
/// Không log nội dung ảnh.
class GeminiClient {
  GeminiClient(this._ai, this._rateLimiter);

  final FirebaseAI _ai;
  final RateLimiter _rateLimiter;

  /// Trả về chuỗi JSON thô của model (chưa parse).
  Future<Result<String>> generateJson({
    required String systemInstruction,
    required Schema schema,
    required List<Part> parts,
  }) async {
    if (!_rateLimiter.tryAcquire()) {
      return const Err(AppFailure(FailureType.rateLimited, ScanStrings.rateLimited));
    }
    // firebase_ai chờ token App Check KHÔNG giới hạn thời gian trước khi gửi request.
    // Nếu debug token chưa được đăng ký, app sẽ treo đến hết aiTimeout và báo nhầm
    // là "AI chậm". Kiểm tra trước để báo đúng lỗi xác thực ngay.
    final appCheckFailure = await _ensureAppCheckToken();
    if (appCheckFailure != null) return Err(appCheckFailure);
    try {
      final model = _ai.generativeModel(
        model: AppConfig.geminiModel,
        systemInstruction: Content.system(systemInstruction),
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: schema,
          // Model Gemini 3.x mặc định "suy nghĩ" nhiều trước khi trả lời nên rất chậm.
          // Phân loại món theo enum không cần suy luận sâu: để mức thấp cho nhanh.
          thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.low),
          // Chặn trường hợp model sinh JSON dài vô tận (lặp lại) làm treo đến hết timeout.
          maxOutputTokens: AppConfig.aiMaxOutputTokens,
        ),
      );
      final stopwatch = Stopwatch()..start();
      final text = await _collectStream(model, parts);
      debugPrint('Gemini responded in ${stopwatch.elapsedMilliseconds} ms');
      if (text.trim().isEmpty) {
        return const Err(AppFailure(FailureType.invalidResponse, ScanStrings.invalidResponse));
      }
      return Ok(text);
    } on TimeoutException catch (e) {
      _log('timeout after ${AppConfig.aiTimeout.inSeconds}s');
      return Err(AppFailure(FailureType.timeout, ScanStrings.timeout, e));
    } on QuotaExceeded catch (e) {
      _log(e);
      return Err(AppFailure(FailureType.quotaExceeded, ScanStrings.quota, e));
    } on SocketException catch (e) {
      _log(e);
      return Err(AppFailure(FailureType.network, ScanStrings.network, e));
    } catch (e) {
      _log(e);
      return Err(mapError(e));
    }
  }

  /// Gọi bằng stream rồi ghép các phần lại thành chuỗi JSON đầy đủ.
  ///
  /// Dùng stream vì lỗi từ máy chủ (ví dụ schema bị từ chối) về ngay trong vài
  /// giây, còn `generateContent` có lúc treo đến hết timeout mới báo.
  /// Hết [AppConfig.aiTimeout] thì hủy stream và ném [TimeoutException].
  static Future<String> _collectStream(GenerativeModel model, List<Part> parts) {
    final buffer = StringBuffer();
    final done = Completer<String>();
    late final StreamSubscription<GenerateContentResponse> subscription;
    subscription = model.generateContentStream([Content.multi(parts)]).listen(
      (chunk) {
        try {
          buffer.write(chunk.text ?? '');
        } catch (e, s) {
          // `text` ném lỗi khi phản hồi bị chặn (an toàn nội dung...).
          if (!done.isCompleted) done.completeError(e, s);
          subscription.cancel();
        }
      },
      onError: (Object e, StackTrace s) {
        if (!done.isCompleted) done.completeError(e, s);
      },
      onDone: () {
        if (!done.isCompleted) done.complete(buffer.toString());
      },
      cancelOnError: true,
    );
    return done.future.timeout(AppConfig.aiTimeout, onTimeout: () {
      subscription.cancel();
      throw TimeoutException('Gemini không phản hồi', AppConfig.aiTimeout);
    });
  }

  /// Phân loại lỗi dựa trên nội dung thông báo (SDK gói lỗi HTTP thành chuỗi).
  @visibleForTesting
  static AppFailure mapError(Object e) {
    final text = e.toString().toLowerCase();
    if (text.contains('app check') ||
        text.contains('appcheck') ||
        text.contains('403') ||
        text.contains('permission_denied') ||
        text.contains('permission denied')) {
      return AppFailure(FailureType.appCheck, ScanStrings.appCheck, e);
    }
    if (text.contains('429') || text.contains('resource_exhausted') || text.contains('quota')) {
      return AppFailure(FailureType.quotaExceeded, ScanStrings.quota, e);
    }
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('connection')) {
      return AppFailure(FailureType.network, ScanStrings.network, e);
    }
    return AppFailure(FailureType.unknown, ScanStrings.unknown, e);
  }

  /// Ghi lỗi ra logcat ở mọi bản build (kể cả APK demo) để chẩn đoán bằng
  /// `adb logcat`. Chỉ ghi thông báo lỗi, không bao giờ ghi nội dung ảnh.
  static void _log(Object e) => debugPrint('Gemini error: $e');

  /// Lấy token App Check (dùng cache nếu còn hạn) với giới hạn thời gian.
  /// Trả về lỗi nếu token bị từ chối (403) hoặc quá lâu không lấy được.
  static Future<AppFailure?> _ensureAppCheckToken() async {
    try {
      await FirebaseAppCheck.instance.getToken().timeout(AppConfig.appCheckTimeout);
      return null;
    } catch (e) {
      _log('App Check: $e');
      return AppFailure(FailureType.appCheck, ScanStrings.appCheck, e);
    }
  }
}
