# Kịch bản demo cuối kỳ – NutriTrack AI

Thời lượng gợi ý: 7–8 phút. Chuẩn bị: 2 điện thoại Android cùng đăng nhập tài khoản demo
(đã có dữ liệu 2 tuần, tuần trước đủ dữ liệu – xem `src/tools/demo_data/README.md`),
1 ly trà sữa thật hoặc ảnh in, 1 thực đơn quán trà sữa.

Chọn mục tiêu **Giảm đường** trong Hồ sơ. Để minh họa với một ngày trống,
ghi hai món bằng **Nhập thủ công**. Chọn loại **Đồ uống** và mức **Độ ngọt** cao
cho cả cà phê sữa và nước ngọt. Có thể dùng mục **Số đo và vận động** để thử sửa hồ sơ.

| # | Thao tác | Điểm cần nhấn mạnh |
| - | --- | --- |
| 1 | Mở app trên máy 1 (đã đăng nhập tài khoản demo). Trang chủ: lời chào, tóm tắt hôm nay, thẻ thử thách tuần | App giúp đạt mục tiêu, không chỉ cung cấp thông tin |
| 2 | Nhấn **Ghi bữa** (nút máy ảnh) → *Quét món ăn* → chụp ly trà sữa | Ảnh nén trong máy, không lưu lên Cloud |
| 3 | Ở **Đang chọn món**, kiểm tra loại món và độ ngọt. Xem hai đồ uống đã ghi. Chọn mức 30% nếu quán hỗ trợ, rồi nhấn **Đổi món**. | Máy 2 vẫn chỉ có hai đồ uống. Món dự định chưa được tính. |
| 4 | Nhấn **Gọi món thông minh** → chọn ảnh chụp màn hình thực đơn hoặc chụp tại quán. | Đối chiếu tên món với thực đơn, xem cách gọi theo mục tiêu và lịch sử hôm nay. |
| 5 | Nhấn **Xem trước món này**, chuyển sang **Đã ăn / uống**, xác nhận cách gọi thực tế, cỡ ly, khẩu phần rồi nhấn **Lưu vào nhật ký**. | Giảm đường là một hành động. Tỷ lệ do quán quy ước không phản ánh chính xác lượng đường trong ly. |
| 6 | Cầm máy 2: bữa vừa lưu hiện ngay ở Trang chủ/Nhật ký | Đồng bộ realtime Firestore |
| 7 | Xem **Bát hôm nay** và món gợi ý ở **Bữa tới thử** trên Trang chủ, thử **Đổi món** rồi mở tab **Báo cáo**. | Đối chiếu thử thách với các món đã lưu. Chỉ số độ ngọt cao chỉ tăng nếu món được đánh giá ở mức cao. |
| 8 | Bật chế độ máy bay trên máy 1 → mở Nhật ký vẫn xem được → *Nhập thủ công* một món → Lưu. Tắt chế độ máy bay → máy 2 nhận được món | Offline persistence |
| 9 | Vuốt xóa một bữa → nhấn *Hoàn tác* → xóa lại → mở **Thùng rác** → Khôi phục | Xóa mềm (tombstone) |
| 10 | Hồ sơ: đổi giao diện Tối, xem giờ nhắc, dòng miễn trừ trách nhiệm | Material 3 Dark/Light, an toàn người dùng |

Nếu mạng yếu hoặc AI hết lượt, chọn **Nhập thủ công**, thêm tên trà sữa,
chọn loại **Đồ uống**, đặt độ ngọt cao rồi chuyển sang **Đang chọn món**.
Gợi ý tại máy vẫn dùng được với nhật ký đã tải.
