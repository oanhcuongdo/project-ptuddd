# Dữ liệu demo (chỉ cho tài khoản demo)

Script `seed_demo.js` tạo dữ liệu 2 tuần để demo báo cáo tuần, thử thách và streak.
**Không dùng cho tài khoản thật** – script từ chối chạy nếu email không chứa chữ `demo`.

Dữ liệu tạo ra:
- Hồ sơ: mục tiêu Giảm cân, đã xác nhận ≥ 18 tuổi (bỏ qua onboarding).
- Tuần trước: 6 ngày có ghi nhận (đủ dữ liệu), 5 đồ uống nhiều đường → app đề xuất
  "tối đa 3 ly đồ uống nhiều đường".
- Tuần này: bữa ăn từ thứ Hai đến hiện tại (giờ Việt Nam).
- Thử thách: 2 tuần trước và tuần trước *Hoàn thành* (streak 2), tuần này
  "Tối đa 3 ly đồ uống nhiều đường" đang diễn ra.
- Món hay ăn cho tính năng "Ăn lại".

## Cách chạy

1. Trong app, **Đăng ký** tài khoản demo, ví dụ `demo.nhom02@gmail.com`.
2. Đã nạp thư viện gợi ý (`../seed_tips`) – script lấy nội dung gợi ý từ `tips.json`.
3. PowerShell:

   ```powershell
   cd nhom02-65ktpm/src/tools/demo_data
   npm install
   $env:GOOGLE_APPLICATION_CREDENTIALS = "D:\keys\nutritrack-service-account.json"
   node seed_demo.js --email demo.nhom02@gmail.com --clear
   ```

   - `--clear`: xóa nhật ký/món hay ăn/thử thách cũ của tài khoản demo trước khi tạo.
   - `--no-challenge`: không tạo thử thách (để demo màn hình đề xuất thử thách).

4. Mở app bằng tài khoản demo. Chạy lại script vào sáng ngày demo để "tuần này" có dữ liệu mới.
