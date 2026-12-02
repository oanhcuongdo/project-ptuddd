# Build và cài APK demo – NutriTrack AI

Nhóm **không phát hành lên Google Play**. APK được cài trực tiếp lên điện thoại Android
dùng để demo hoặc lên máy ảo (Android Emulator).

## 1. App Check cho APK demo

Mọi bản build (debug lẫn release) đều dùng **App Check Debug provider**
(`lib/core/firebase/firebase_bootstrap.dart`). Không dùng Play Integrity vì nó chỉ xác thực
được app cài từ Google Play.

Mỗi máy chạy app phải có một debug token được đăng ký trong Firebase Console, nếu không
mọi chức năng AI sẽ báo "Không xác thực được ứng dụng với dịch vụ AI". Có hai cách:

### Cách A – Token cố định (nên dùng cho APK demo)

1. Tạo một mã UUID:

   ```powershell
   [guid]::NewGuid().ToString()
   ```

2. *Firebase Console → Build → App Check → Apps → (app Android) → ⋮ → Manage debug tokens →
   Add debug token*: dán UUID, đặt tên `demo-apk`.
3. Build APK kèm token (mục 3).

Mọi điện thoại và máy ảo cài APK này đều qua được App Check, cài lại app cũng không phải
thêm token.

> **Giữ kín token:** không ghi UUID vào code, không commit, không gửi APK này ra ngoài nhóm.
> Token nằm trong APK, ai có APK đều dùng được lượt Gemini miễn phí của nhóm. Sau buổi demo,
> xóa token `demo-apk` trong Console.

### Cách B – Token tự sinh (dùng khi code bằng `flutter run`)

Build không kèm token. Mỗi lần cài app (hoặc xóa dữ liệu app), SDK sinh token mới và in ra logcat:

```powershell
adb logcat | findstr DebugAppCheckProvider
```

Copy chuỗi sau `Enter this debug secret into the allow list...` rồi thêm vào Console như bước 2 ở trên.

## 2. Khóa ký APK (không bắt buộc)

Nếu không có file `android/key.properties`, APK release được ký bằng **khóa debug của máy build**.
SHA-1 của máy đó đã được thêm ở mục 3 của `firebase_setup.md`, nên đăng nhập Google chạy được luôn.
→ **Nên build APK demo trên một máy cố định** (máy đã đăng ký SHA-1).

APK build trên hai máy khác nhau có chữ ký khác nhau, nên cài đè sẽ báo lỗi. Khi đó gỡ app cũ trước
(dữ liệu đã đồng bộ lên Firestore vẫn còn, chỉ mất phần chưa kịp đồng bộ):

```powershell
adb uninstall com.nhom02.nutritrack.nutritrack_ai
```

<details>
<summary>Muốn cả nhóm dùng chung một chữ ký (tùy chọn)</summary>

```powershell
keytool -genkey -v -keystore D:\keys\nutritrack-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nutritrack
keytool -list -v -keystore D:\keys\nutritrack-release.jks -alias nutritrack
```

Tạo `nhom02-65ktpm/src/android/key.properties` (**không commit**, đã có trong `android/.gitignore`):

```properties
storePassword=<mật khẩu keystore>
keyPassword=<mật khẩu key>
keyAlias=nutritrack
storeFile=D:/keys/nutritrack-release.jks
```

Thêm SHA-1 và SHA-256 của keystore này vào *Project settings → Android app*, rồi tải lại
`google-services.json`.

</details>

## 3. Build và cài đặt

```powershell
cd nhom02-65ktpm/src
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=APP_CHECK_DEBUG_TOKEN=<uuid ở mục 1>
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

- APK nằm ở `build/app/outputs/flutter-apk/app-release.apk` (không commit APK lên Git).
- Cài lên điện thoại không cần `adb`: chép APK qua cáp USB, mở file trên điện thoại và cho phép
  *Cài ứng dụng không rõ nguồn gốc* khi được hỏi.

## 4. Chạy trên máy ảo (Android Emulator)

- Trong *Device Manager* của Android Studio, chọn system image có biểu tượng **Google Play**
  (cần Google Play services để đăng nhập Google), nên dùng Android 13 trở lên để thử quyền thông báo.
- Muốn đăng nhập Google, trước tiên đăng nhập một tài khoản Google trong *Settings* của máy ảo.
- Cài APK: kéo thả file APK vào cửa sổ máy ảo, hoặc `adb install -r ...` như mục 3.
- Camera máy ảo chỉ là cảnh giả lập. Để thử quét món, kéo thả ảnh món ăn vào máy ảo (ảnh vào thư mục
  *Downloads*) rồi chọn **Chọn ảnh có sẵn** trong app.
- Thông báo nhắc trên máy ảo có thể đến trễ vài phút (app dùng lịch không chính xác tuyệt đối
  để tiết kiệm pin); kiểm tra đúng giờ nên làm trên máy thật.

## 5. Checklist trước demo

- [ ] Token `demo-apk` đã có trong *App Check → Manage debug tokens*, APK build kèm token đó.
- [ ] Đã bật **Enforce** cho Firebase AI Logic trong App Check và AI vẫn trả kết quả.
- [ ] Đăng nhập Email và Google trên APK demo.
- [ ] Quét món, nhập tên món, gọi món thông minh đều trả kết quả.
- [ ] Thông báo nhắc hiện đúng giờ trên máy thật.
- [ ] Chạy `tools/demo_data` cho tài khoản demo vào sáng ngày demo.
- [ ] Thử tắt mạng → thêm món → bật mạng → đồng bộ.
- [ ] Sau demo: xóa token `demo-apk` trong Console.
