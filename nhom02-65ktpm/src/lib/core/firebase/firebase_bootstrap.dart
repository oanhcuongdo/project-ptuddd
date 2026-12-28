import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Khởi tạo Firebase theo đúng thứ tự:
/// 1. Firebase.initializeApp
/// 2. App Check (BẮT BUỘC trước khi dùng Firebase AI Logic)
/// 3. Firestore offline persistence
class FirebaseBootstrap {
  FirebaseBootstrap._();

  /// Nhóm cài APK trực tiếp lên máy demo/máy ảo (không phát hành qua Google Play),
  /// nên mọi bản build (debug lẫn release) đều dùng Debug provider.
  /// Play Integrity chỉ xác thực được app cài từ Google Play; nếu sau này phát hành
  /// qua Play thì build với: --dart-define=USE_PLAY_INTEGRITY=true
  static const bool _usePlayIntegrity = bool.fromEnvironment('USE_PLAY_INTEGRITY');

  /// Debug token cố định (tùy chọn), truyền lúc build:
  /// `flutter build apk --release --dart-define=APP_CHECK_DEBUG_TOKEN=<uuid>`
  /// Đăng ký token này một lần trong Firebase Console là mọi máy demo/máy ảo cài APK
  /// đều dùng được, cài lại app cũng không đổi. Để trống thì mỗi lần cài app sinh
  /// token mới (in trong logcat). KHÔNG ghi token vào code hay commit lên Git.
  /// Xem docs/release_build.md.
  static const String _debugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

  static Future<void> initialize() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    // App Check chứng minh request đến từ app thật, chống lạm dụng quota Gemini.
    // Token debug phải được thêm vào
    // Firebase Console > App Check > Apps > Manage debug tokens.
    final debugToken = _debugToken.isEmpty ? null : _debugToken;
    await FirebaseAppCheck.instance.activate(
      providerAndroid: _usePlayIntegrity
          ? const AndroidPlayIntegrityProvider()
          : AndroidDebugProvider(debugToken: debugToken),
      providerApple: _usePlayIntegrity
          ? const AppleAppAttestProvider()
          : AppleDebugProvider(debugToken: debugToken),
    );

    // Bật cache offline: xem nhật ký và thêm món khi mất mạng,
    // có mạng lại thì Firestore tự đồng bộ.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }
}
