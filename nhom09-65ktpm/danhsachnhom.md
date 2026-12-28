# Danh Sách Thành Viên - Nhóm 09

- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Tên đề tài / Ứng dụng:** Ứng Dụng Kỷ Luật Cá Nhân Cải Thiện Kỹ Năng Giao Tiếp Và Vượt Rào Cản Ngôn Ngữ (BuddyTalk)
- **Giảng viên hướng dẫn:** ThS. Đỗ Oanh Cường

## Bảng Thông Tin Thành Viên

| STT | Họ và Tên | Mã Sinh Viên | Lớp Sinh Hoạt | Vai Trò | Nhiệm Vụ Phân Công | Đóng Góp (%) | Email |
| :-: | :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| **1** | **Phạm Văn Hưng** | **2351170598** | 65KTPM | Trưởng nhóm | Quản lý dự án, Thiết kế CSDL, Đăng nhập / Đăng ký (Email & Google) & Thiết lập hồ sơ, Quản lý phòng học, Kiểm duyệt thành viên phòng học, Phân quyền thành viên trong phòng học (Chủ phòng, Trợ giảng, Người dùng), Bảng Thông tin phòng, Nhắn tin Realtime, Lên lịch học bằng Video Call, Điểm danh & Tính chuỗi ngày học theo phòng, Dashboard học tập quản lý Streak | 100% | phamvanhung21122004@gmail.com |
| **2** | **Trịnh Trung Kiên** | **2251172396** | 65KTPM | Thành viên | Thiết kế UI/UX Material 3 toàn ứng dụng, Lập trình Phân hệ Quản lý Buổi luyện tập (Practice Sessions): Tạo lịch hẹn, Đồng hồ đếm giờ học (Session Timer 15-30p), Đánh giá buổi học và Thống kê tổng giờ luyện tập | 100% | trinhkien0103@gmail.com |
| **3** | **Đỗ Việt Tiến** | **2251243452** | 65KTPM | Thành viên | Lập trình Phân hệ Tìm kiếm & Ghép cặp bạn đồng hành (Buddy Matching) theo ngôn ngữ bù trừ và bộ lọc trình độ | 100% | tien.dv.65ktpm@gmail.com |
| **4** | **Cao Đức Đạo** | **2351170581** | 65KTPM | Thành viên | Lập trình Phân hệ Gợi ý chủ đề & Kịch bản hội thoại tình huống (Conversation Topics): Kịch bản mẫu theo cấp độ A1-B2, gợi ý câu mở đầu hội thoại | 100% | caoducdao17022005@gmail.com |
| **5** | **Trương Tuấn Hải** | **2351170590** | 65KTPM | Thành viên | Lập trình Phân hệ Trợ lý Dịch thuật tức thì (Translation Assistant) & Sổ tay từ vựng: Tích hợp API Dịch song ngữ (Trung - Việt - Anh), nút dịch nhanh trong chat, tra cứu và lưu từ mới | 100% | tuanhaiii2005@gmail.com |

## Hướng Dẫn Thiết Lập Môi Trường Và Khởi Chạy Ứng Dụng

### 1. Yêu cầu môi trường
- Flutter SDK: Phiên bản 3.x trở lên
- Dart SDK: Phiên bản 3.x trở lên
- Trình soạn thảo / IDE: Visual Studio Code hoặc Android Studio (đã cài Flutter & Dart extension)
- Thiết bị chạy thử nghiệm: Máy ảo Android Emulator / Thiết bị thật Android (Android 8.0+) hoặc Windows Desktop

### 2. Các bước cài đặt và khởi chạy ứng dụng
```bash
# 1. Di chuyển vào thư mục mã nguồn ứng dụng
cd nhom09-65ktpm/src

# 2. Cài đặt các gói phụ thuộc (Dependencies)
flutter pub get

# 3. Kiểm tra mã nguồn (Đảm bảo 0 lỗi)
flutter analyze

# 4. Chạy kiểm thử tự động (Unit Tests)
flutter test

# 5. Tạo file .env từ .env.example và khởi chạy trên Web (Chrome)
flutter run -d chrome --web-port=5000 --dart-define-from-file=.env

# 6. Khởi chạy trên Android Emulator / Thiết bị thật (đặt google-services.json vào android/app/ nếu dùng Google Sign-In)
flutter run -d <device_id> --dart-define-from-file=.env
```
