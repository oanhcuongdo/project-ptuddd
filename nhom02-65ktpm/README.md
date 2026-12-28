# NutriTrack AI — Nhóm 02 (65KTPM)

Đồ án cuối kỳ học phần **Phát triển ứng dụng cho các thiết bị di động (PTUDDD)**.  
**NutriTrack AI** là ứng dụng di động hỗ trợ gợi ý và hình thành thói quen ăn uống lành mạnh bằng nhận diện hình ảnh (**Firebase AI Logic – Gemini**) và điện toán đám mây (**Firebase**).

---

## Cấu trúc thư mục nhóm

```text
nhom02-65ktpm/
├── danhsachnhom.md                                       # Danh sách thành viên, phân công & danh sách nhánh
├── README.md                                             # Tài liệu tổng quan và hướng dẫn nhanh
├── docs/
│   ├── TH4_De_cuong_Project_cuoi_ky_NutriTrack_AI.docx   # Đề cương chi tiết dự án
│   ├── firebase_setup.md                                 # Hướng dẫn cấu hình Firebase (gói Spark)
│   ├── demo_script.md                                    # Kịch bản demo sản phẩm cuối kỳ
│   ├── test_report.md                                    # Báo cáo kiểm thử tự động & thủ công
│   └── release_build.md                                  # Hướng dẫn ký và đóng gói APK Release
└── src/                                                  # Mã nguồn Flutter/Dart & công cụ seed dữ liệu
```

---

## Thành viên & Phân công
Xem chi tiết tại [danhsachnhom.md](danhsachnhom.md).

## Hướng dẫn cài đặt & chạy nhanh
Xem chi tiết kỹ thuật trong [src/README.md](src/README.md) và [docs/firebase_setup.md](docs/firebase_setup.md).

```bash
cd nhom02-65ktpm/src
flutter pub get
flutter analyze
flutter test
flutter run
```
