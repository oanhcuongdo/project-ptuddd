import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Quản lý khởi tạo Firebase Authentication từ file `.env`
/// (chạy bằng `flutter run -d chrome --dart-define-from-file=.env`).
class FirebaseConfig {
  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String authDomain =
      String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const String storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static bool get isConfigured =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  /// Khởi tạo Firebase an toàn cho cả Chrome Web và Android:
  /// - Trên Android có `google-services.json`, native SDK tự tạo app `[DEFAULT]` trước `main()`,
  ///   nên gọi `Firebase.initializeApp()` (không truyền `options`) để tránh lỗi `core/duplicate-app`.
  /// - Trên Chrome Web (hoặc Android không có `google-services.json`) dùng biến `FIREBASE_*` từ `.env`.
  static Future<void> initialize() async {
    if (Firebase.apps.isNotEmpty) return;

    if (!kIsWeb) {
      try {
        await Firebase.initializeApp();
        debugPrint(
          '[FirebaseConfig] Kết nối Firebase (Android native) thành công: '
          '${Firebase.app().options.projectId}',
        );
        return;
      } on FirebaseException catch (e) {
        if (e.code == 'duplicate-app') {
          debugPrint('[FirebaseConfig] Tái sử dụng phiên Firebase [DEFAULT] sẵn có.');
          return;
        }
        // Không có google-services.json -> fallback sang biến môi trường .env bên dưới
      } catch (_) {
        // Fallback sang biến môi trường .env bên dưới
      }
    }

    if (!isConfigured) {
      debugPrint(
        '[FirebaseConfig] Chưa có biến FIREBASE_* trong .env. '
        'Hãy điền key Firebase Console vào file .env để bật Đăng nhập thật.',
      );
      return;
    }

    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          authDomain: authDomain.isEmpty ? null : authDomain,
          storageBucket: storageBucket.isEmpty ? null : storageBucket,
        ),
      );
      debugPrint('[FirebaseConfig] Kết nối Firebase thành công: $projectId');
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        debugPrint('[FirebaseConfig] Tái sử dụng phiên Firebase [DEFAULT] sẵn có.');
        return;
      }
      rethrow;
    }
  }
}
