# Danh Sách Thành Viên - Nhóm 18

- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Tên đề tài / Ứng dụng:** Ứng dụng kết nối & tình nguyện xe máy
- **Giảng viên hướng dẫn:** ThS. Đỗ Oanh Cường
- **Nhánh làm việc chính:** `nhom18-65ktpm`

## Bảng Thông Tin Thành Viên

| STT | Họ và Tên | Mã Sinh Viên | Lớp Sinh Hoạt | Vai Trò | Nhiệm Vụ Phân Công | Đóng Góp (%) | Email |
| :-: | --------- | ------------ | ------------- | ------- | ------------------ | :----------: | ----- |
| 1 | Lục Văn Thuận | 2351170624 | 65KTPM | Trưởng nhóm | Thu thập & phân tích yêu cầu; khởi tạo hạ tầng Flutter & Supabase (CSDL PostGIS, RLS, Trigger, RPC, Storage), xác thực & phân luồng vai trò (UC-01), review/merge 4 phân hệ, bản đồ `flutter_map`/OSRM, chuẩn hóa giao diện HCI, kiểm thử và tổng hợp báo cáo | 100% | lucthuan1601@gmail.com |
| 2 | Nguyễn Khắc Minh Hiếu | 2251162000 | 65KTPM | Thành viên | Mô hình hóa yêu cầu: vẽ biểu đồ Use Case tổng quát và 4 biểu đồ phân rã theo tác nhân; phát triển phân hệ Chủ tiệm (UC-09, UC-10, UC-11) & Quản trị (UC-14, UC-15) cùng kiểm thử liên quan | 100% | 272480152+Jhin4444Nice@users.noreply.github.com |
| 3 | Trần Văn Hồng Quân | 2351170613 | 65KTPM | Thành viên | Đặc tả Use Case UC-01 đến UC-07; phát triển phân hệ Khách hàng (Rider: UC-02 → UC-06 — định vị GPS, tìm kiếm/lọc tiệm realtime, chi tiết tiệm, gọi hotline, chỉ đường) cùng kiểm thử liên quan | 100% | quantranhq05@gmail.com |
| 4 | Hoàng Tùng | 2351170630 | 65KTPM | Thành viên | Đặc tả Use Case UC-08 đến UC-15; phát triển luồng SOS (UC-07, UC-12), đánh giá dịch vụ (UC-08), hồ sơ & sẵn sàng Tình nguyện viên (UC-11, UC-13), Edge Function thông báo đẩy FCM cùng kiểm thử liên quan | 100% | hgod654@gmail.com |

## Cấu Trúc Thư Mục Nhóm

```text
nhom18-65ktpm/
├── danhsachnhom.md                         # Thông tin thành viên, phân công và hướng dẫn chạy
├── docs/                                   # Báo cáo đồ án, đặc tả Use Case và sơ đồ thiết kế
│   ├── UngDungKetNoi&TinhNguyenXeMay.docx  # Báo cáo tổng hợp đồ án môn học
│   ├── dac-ta-use-case-uc01-uc07.md        # Đặc tả Use Case UC-01 → UC-07
│   ├── dac-ta-use-case-uc08-uc15.md        # Đặc tả Use Case UC-08 → UC-15
│   └── khac_minh_hieu/                     # Bộ sơ đồ Use Case (.drawio và ảnh PNG)
├── src/                                    # Mã nguồn ứng dụng Flutter (Android / Web) và unit/widget test
└── supabase/                               # Kịch bản SQL (01 → 06) và Edge Function notify-sos (FCM)
```

## Hướng Dẫn Thiết Lập Môi Trường Và Khởi Chạy Ứng Dụng

### 1. Công cụ và công nghệ sử dụng
- **Frontend:** Flutter SDK (Dart `>= 3.x`), bản đồ `flutter_map` (nền Esri/OpenStreetMap), Nominatim Geocoding và OSRM Routing (không yêu cầu khóa Google Maps API).
- **Backend:** Supabase (Authentication, PostgreSQL + PostGIS, Row Level Security, Storage, Realtime, Edge Functions).
- **Thông báo đẩy (tùy chọn):** Firebase Cloud Messaging (FCM) qua Edge Function `supabase/functions/notify-sos`.
- **Môi trường chạy:** Android Studio (Android SDK + Emulator / thiết bị Android bật *USB Debugging*) hoặc trình duyệt Chrome (Flutter Web).

### 2. Khởi tạo Cơ sở dữ liệu Supabase
1. Tạo project mới trên [Supabase Dashboard](https://supabase.com/dashboard).
2. Mở **SQL Editor** và chạy lần lượt các tệp trong thư mục `supabase/`:
   - `01_schema.sql` → `02_rls.sql` → `03_functions.sql` → `04_storage.sql`
   - Tạo sẵn các tài khoản test trong **Authentication → Users** (xem chi tiết tại `supabase/README.md`), sau đó chạy `05_seed.sql` và `06_sos_volunteer.sql`.
3. Lấy `Project URL` và `anon public key` tại **Project Settings → API** *(tuyệt đối không dùng `service_role key`)*.

### 3. Cấu hình biến môi trường và cài đặt thư viện
Di chuyển vào thư mục mã nguồn `nhom18-65ktpm/src/`:

```bash
cd nhom18-65ktpm/src
flutter pub get
```

Tạo tệp cấu hình cục bộ `env.json` từ tệp mẫu `env.json.example` *(tệp `env.json` đã được `.gitignore` loại trừ)*:

```bash
# Windows (PowerShell)
Copy-Item env.json.example env.json

# macOS / Linux
cp env.json.example env.json
```

Điền `SUPABASE_URL` và `SUPABASE_ANON_KEY` vào `env.json` (các trường `FIREBASE_*` có thể để trống nếu chỉ thử nghiệm SOS qua Supabase Realtime khi đang mở ứng dụng).

### 4. Khởi chạy và kiểm thử ứng dụng

```bash
# Chạy ứng dụng trên Android Emulator / thiết bị thật
flutter run --dart-define-from-file=env.json

# Hoặc chạy nhanh trên trình duyệt Chrome (Web)
flutter run -d chrome --dart-define-from-file=env.json

# Kiểm tra phân tích tĩnh và chạy toàn bộ kiểm thử tự động
flutter analyze
flutter test
```

### 5. Tài khoản thử nghiệm (sau khi chạy `supabase/05_seed.sql`)

| Vai trò | Email | Mật khẩu gợi ý |
| ------- | ----- | -------------- |
| Khách hàng (Rider) | `rider1@test.local` | `123456` |
| Chủ tiệm (Shop Owner) | `owner1@test.local`, `owner2@test.local` | `123456` |
| Tình nguyện viên (Volunteer) | `volunteer1@test.local`, `volunteer2@test.local` | `123456` |
| Quản trị viên (Admin) | `admin@test.local` | `123456` |
