# Hướng dẫn chụp ảnh demo HealthyLife

Bộ ảnh giao diện hiện tại phục vụ [Issue #12](https://github.com/trggg2185/project-ptdudd/issues/12) và báo cáo nghiệm thu. Lưu ảnh từ điện thoại thật vào `android/` và ảnh từ Chrome vào `web/`. Giữ tên tệp trong bảng để nhóm dễ đối chiếu.

## Chuẩn bị dữ liệu thử

- Mở **HealthyLife** trên Redmi 12 5G. Chụp màn hình đăng nhập khi các ô email và mật khẩu còn trống.
- Đăng nhập bằng tài khoản thử đã được cấp quyền dữ liệu. Nếu các mục bị khóa, chọn **Cá nhân → Kiểm tra lại quyền** hoặc dùng nút này trên màn hình chờ cấp quyền.
- Dùng tên và dữ liệu mẫu. Chụp vùng ứng dụng không có email cá nhân, mật khẩu, tọa độ nhà hoặc dữ liệu sức khỏe thật. Dùng cùng tài khoản thử trên Android và Web nếu muốn dùng lại các bản ghi đã đồng bộ.

## Ảnh trên Android thật

Bộ 8 ảnh dưới đây được chụp bằng Redmi 12 5G chạy Android 15 và lưu theo định dạng JPEG gốc của điện thoại.

| Tên tệp trong `android/` | Vào đâu và chụp gì |
| --- | --- |
| [01_auth_login.jpg](android/01_auth_login.jpg) | Mở app trước khi đăng nhập. Chụp toàn màn hình thấy form email, mật khẩu và nút đăng nhập. |
| [02_profile_schedule.jpg](android/02_profile_schedule.jpg) | Sau khi đăng nhập, chọn **Cá nhân → Hồ sơ & Lịch → Lịch bận → Thêm khoảng bận**. Lưu ca thử `22:00–06:00`. Chụp danh sách **Lịch bận** thấy ca vừa lưu và giờ qua ngày. |
| [03_habits_streak.jpg](android/03_habits_streak.jpg) | Vào **Kỷ luật → Thói quen**. Ảnh hiện tại ghi lại danh sách với `uống nước demo` và streak bằng 0. Để minh chứng lịch tuần sau check-in, nhấn **Đánh dấu đã làm** rồi mở thẻ thói quen để chụp phần chi tiết. |
| [04_sleep_routine_1col.jpg](android/04_sleep_routine_1col.jpg) | Chọn **Nhật ký → Giấc ngủ → Ghi giấc ngủ**. Lưu một khoảng đã qua, ví dụ `23:00` tối hôm trước đến `06:30` sáng hôm sau, và chọn mức tỉnh táo. Quay lại, chọn **Lịch sinh hoạt 24h** rồi chụp dải giờ trên Android. |
| [05_activity_gps_or_manual.jpg](android/05_activity_gps_or_manual.jpg) | Chọn **Nhật ký → Vận động**. Ở nơi công cộng, cấp quyền vị trí khi app hỏi rồi thử **Bắt đầu → Tạm dừng → Tiếp tục → Dừng → Lưu buổi tập**. Để **Lưu tuyến đường** tắt khi làm minh chứng. Chụp mục nhật ký vừa lưu cùng thời lượng và quãng đường. Có thể ghi thêm một buổi bằng **Lưu nhật ký thủ công** để so sánh hai nguồn. |
| [06_nutrition_camera_offline.jpg](android/06_nutrition_camera_offline.jpg) | Chọn **Nhật ký → Bữa ăn** lúc còn mạng để tải màn hình. Nhập món thử, bấm **Chụp ảnh bữa ăn** và chụp món mẫu. Tắt mạng trước khi bấm **Lưu nhật ký bữa ăn**. Chụp khi app hiển thị ảnh hoặc nhật ký đang chờ đồng bộ. Bật mạng lại, bấm **Đồng bộ nhật ký** hoặc **Thử đồng bộ … ảnh đang chờ**, rồi kiểm tra bản ghi đã đồng bộ. |
| [07_insights_dashboard_1col.jpg](android/07_insights_dashboard_1col.jpg) | Chọn **Tổng quan** ở thanh điều hướng dưới. Dùng bộ chọn tuần để mở tuần có các bản ghi thử. Ảnh hiện tại ghi lại những thẻ chỉ số sau khi cuộn. Phần đầu màn hình có khung ngày của tuần nếu cần chụp bổ sung. |
| [08_insights_breakdown_1col.jpg](android/08_insights_breakdown_1col.jpg) | Trong **Tổng quan**, cuộn xuống **Chi tiết từng thói quen trong tuần**. Chụp lịch theo ngày và các trạng thái thực sự xuất hiện, ví dụ **Hoàn thành**, **Bỏ qua có lý do**, **Chưa ghi nhận**. |

## Ảnh trên Web

Chạy app chính từ thư mục `nhom06-65ktpm/src`.

```powershell
flutter run -d chrome --web-port=5000
```

Mở cửa sổ Chrome đủ rộng để hiện bố cục hai cột, chẳng hạn `1280px`. Thanh điều hướng có thể nằm bên trái.

| Tên tệp trong `web/` | Vào đâu và chụp gì |
| --- | --- |
| [01_auth_login_web.png](web/01_auth_login_web.png) | Mở trang trước khi đăng nhập. Giữ trống thông tin đăng nhập rồi chụp phần giao diện HealthyLife. |
| [02_profile_schedule.png](web/02_profile_schedule.png) | **Cá nhân → Hồ sơ & Lịch → Lịch bận**. Chụp ca thử `22:00–06:00`. |
| [03_habits_streak.png](web/03_habits_streak.png) | **Kỷ luật → Thói quen**. Ảnh hiện tại cho thấy danh sách với `uống nước demo` và streak bằng 0. Mở thẻ thói quen để xem chi tiết chuỗi ngày và lịch tuần. |
| [04_sleep_routine_2col.png](web/04_sleep_routine_2col.png) | **Nhật ký → Giấc ngủ**. Chụp cả hai cột **Nhật ký & Tổng quan** và **Lịch sinh hoạt 24h**. |
| [05_nutrition_online.png](web/05_nutrition_online.png) | **Nhật ký → Bữa ăn**. Ảnh cho thấy bữa ăn thử đã lưu và có ảnh riêng tư. |
| [06_insights_dashboard_2col.png](web/06_insights_dashboard_2col.png) | **Tổng quan**. Ảnh chụp đầu dashboard với khoảng ngày, các chỉ số và nhãn nguồn dữ liệu. |
| [07_insights_breakdown_2col.png](web/07_insights_breakdown_2col.png) | **Tổng quan → Chi tiết từng thói quen trong tuần**. Ảnh cho thấy lịch chi tiết theo ngày và ghi chú tổng kết. |

## Lấy ảnh Android trực tiếp qua USB

Trên Redmi, mở đúng màn hình rồi dùng phím nguồn và giảm âm lượng để chụp. Trong PowerShell ở `nhom06-65ktpm/src`, xem tên ảnh HealthyLife và chép ảnh cần dùng. Điền đúng tên ảnh trên Redmi và tên đích theo từng hàng trong bảng.

```powershell
$adb = 'D:\App_hoc_tap\AndroidSDK\platform-tools\adb.exe'
& $adb -s fbbdece9d463 shell ls -t /sdcard/DCIM/Screenshots |
  Where-Object { $_ -like 'Screenshot_*_vn.edu.nhom06.healthylife.jpg' }
$photo = '<tên ảnh JPG trên Redmi>'
& $adb -s fbbdece9d463 pull "/sdcard/DCIM/Screenshots/$photo" ../docs/demo/android/01_auth_login.jpg
```

Trong bản ghi nghiệm thu, ghi thiết bị, phiên bản Android hoặc trình duyệt, luồng đã thử và nguồn dữ liệu. Nếu chạy màn hình xem trước `lib/features/insights/presentation/pages/weekly_insights_demo_main.dart`, ghi rõ ảnh dùng fixture. Khi đủ ảnh, đính [PR #22](https://github.com/trggg2185/project-ptdudd/pull/22) và cập nhật các tiêu chí đã kiểm chứng trong [Issue #12](https://github.com/trggg2185/project-ptdudd/issues/12).
