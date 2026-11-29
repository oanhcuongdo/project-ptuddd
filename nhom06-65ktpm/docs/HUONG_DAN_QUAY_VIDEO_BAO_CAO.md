# Kịch bản quay video báo cáo HealthyLife

**Nhóm 06 · Lớp học phần 65KTPM · Phát triển ứng dụng di động**

Quay khoảng **9–10 phút**. Dùng Redmi để demo luồng chính, Chrome để cho thấy bố cục trên Web. Nếu lớp có giới hạn thời lượng, dùng [bản rút gọn 5 phút](#bản-rút-gọn-5-phút).

Kể xuyên suốt một tình huống. Một người làm ca đêm muốn duy trì vận động, nghỉ ngơi và ăn uống đều đặn. Họ khai báo ca làm và giờ nghỉ, nhận gợi ý, duyệt lịch, ghi lại những gì đã làm rồi xem tổng kết tuần. Mỗi cảnh trả lời một câu hỏi mà người dùng có thể đặt ra.

## 1. Chuẩn bị trước khi quay

### Mở đúng bản ứng dụng

1. Mở **HealthyLife** đã cài trên Redmi. Giữ màn hình theo chiều dọc. Nếu cần cài lại bản hiện tại, mở khóa Redmi, kết nối USB rồi mở PowerShell ở thư mục gốc dự án. Thay `ID_DIEN_THOAI` bằng ID của Redmi từ lệnh `flutter devices` trước khi chạy dòng cuối.

   ```powershell
   cd .\nhom06-65ktpm\src
   flutter devices
   flutter run -d 'ID_DIEN_THOAI'
   ```

2. Chuẩn bị Chrome trong một cửa sổ riêng. Từ thư mục `nhom06-65ktpm/src`, chạy lệnh sau. Mở cửa sổ đủ rộng để thấy hai cột ở màn hình Giấc ngủ hoặc Tổng quan.

   ```powershell
   flutter run -d chrome --web-port=5000
   ```

3. Dùng tài khoản thử đã được cấp quyền dữ liệu. Thử đăng nhập và mở các tab **Tổng quan**, **Kỷ luật**, **Nhật ký**, **Nhắc lịch** và **Cá nhân** trên Redmi. Đăng nhập trước trên Chrome để sẵn màn hình **Tổng quan**. Nếu app đang chờ cấp quyền, chọn **Kiểm tra lại quyền** sau khi tài khoản thử đã được cấp quyền.
4. Khi lấy cảnh đăng nhập, quay form lúc hai ô còn trống. Dừng quay để nhập thông tin, sau đó quay tiếp từ màn hình Tổng quan. Dùng dữ liệu mẫu trong toàn bộ video. Kéo gọn thông báo cá nhân và đóng các cửa sổ có thông tin đăng nhập trước khi quay.

### Chuẩn bị một hồ sơ và vài bản ghi mẫu

Các giá trị dưới đây là dữ liệu cho nhân vật minh họa. Chọn ngày trong tuần bạn định mở ở **Tổng quan** và giữ cùng tuần đó khi ghi nhật ký. Chạy thử cả luồng một lượt để kiểm tra gợi ý, duyệt lịch và tải lại tổng kết.

| Dữ liệu | Giá trị mẫu và cách chuẩn bị |
| --- | --- |
| Hồ sơ | Làm việc theo ca, từ 18 tuổi, mục tiêu **Vận động thường xuyên**, mức **Ít vận động hoặc mới bắt đầu**, múi giờ `Asia/Ho_Chi_Minh`. Chọn 3 buổi/tuần, 30 phút/buổi và sở thích **Đi bộ**. |
| Điều kiện gợi ý | Ví dụ ngân sách tập 0 đồng, ngân sách bữa ăn 60.000 đồng, thảm tập nếu muốn thấy thêm gợi ý phù hợp. Với hồ sơ giả này có thể chọn **Đã xác nhận không có dị ứng**. Khi dùng hồ sơ khác, giữ đúng thông tin dị ứng của hồ sơ đó. |
| Ca làm và giờ ngủ mong muốn | Ca `22:00–06:00`, đi lại 20 phút mỗi chiều, giờ ngủ mong muốn `08:00–15:00`. Chọn một ngày còn ở phía trước để có thời gian tạo và duyệt lịch khi quay. |
| Thói quen | Tạo **Uống nước sau khi thức dậy**, chọn **Hằng ngày**. Chừa hôm nay để quay thao tác **Đánh dấu đã làm**. Nếu có các bản ghi từ ngày trước, giữ lại để xem chi tiết tuần. |
| Ngủ, vận động, bữa ăn | Chuẩn bị một khoảng ngủ đã kết thúc, 10–15 phút đi bộ và một món ăn mẫu. Có thể lưu sẵn vài bản ghi cùng tuần để tổng kết dễ đọc, rồi ghi thêm một mục trong lúc quay. |

**Kiểm tra chế độ lập lịch trước khi quay.** Vào **Cá nhân → Hồ sơ & Lịch → Hồ sơ** và kiểm tra mục **Tôi cần hướng dẫn chuyên môn trước khi lập lịch tự động**. Bật mục này khi hồ sơ cần hướng dẫn chuyên môn. App sẽ hiện lịch thủ công và nút **Thêm hoạt động**. Để quay cảnh **Tạo lịch nháp**, dùng hồ sơ thử mô phỏng người trưởng thành đã đủ thông tin và có thể tự sắp lịch. Nếu đang quay bằng hồ sơ cần hướng dẫn, demo luồng thủ công như bên dưới.

Nếu buổi quay thử đã tạo lịch cho tuần này, ở cảnh quay chính dùng **Chỉnh lịch** hoặc chọn một tuần tương lai chưa có lịch duyệt để quay **Tạo lịch nháp**. Nếu dùng tuần tương lai để demo duyệt lịch, quay lại tuần có nhật ký ở cuối video và nói rõ đang đổi tuần.

### Thu hình và tiếng

1. Trên Redmi, mở bảng điều khiển nhanh, chọn **Ghi màn hình** hoặc **Trình ghi màn hình** nếu có. Đọc thử một câu trong 10 giây và phát lại để kiểm tra micro. Với Chrome, quay riêng vùng trình duyệt bằng công cụ ghi màn hình trên máy tính. Mở thử cả hai clip để kiểm tra chữ và tiếng.
2. Quay riêng từng cảnh bên dưới để quay lại được đoạn bị lỗi. Mỗi lần bấm, giữ màn hình kết quả khoảng 2–3 giây. Khi chụp ảnh bữa ăn, hướng camera vào món mẫu, tránh lọt người hoặc giấy tờ vào khung hình.
3. Nếu đọc lời thoại sau khi quay, tắt tiếng clip gốc rồi thu giọng theo thứ tự cảnh. Cắt các đoạn chờ tải, gõ thông tin hoặc nhập giờ quá lâu. Giữ vài giây ở màn hình để người xem kịp đọc lý do gợi ý và kết quả lưu.

## 2. Quay lần lượt theo kịch bản

### 0:00–0:35 · Giới thiệu đề tài

**Trên màn hình.** Quay trang đầu của [báo cáo](HealthyLife_Nhom06_De_cuong.docx) hoặc màn hình đăng nhập trống. Hiện tên **HealthyLife — Trợ lý kỷ luật và lối sống lành mạnh**, nhóm 06 và lớp 65KTPM. Nếu bạn là Nguyễn Thế Trưởng, giới thiệu phần mình phụ trách gồm đăng nhập, hồ sơ, lập lịch tuần và tích hợp luồng chung.

**Lời thoại.** “Em chào thầy. Em là [họ tên], đại diện nhóm 06 lớp 65KTPM. Nhóm em thực hiện HealthyLife, ứng dụng giúp người dùng duy trì thói quen và sắp xếp vận động, bữa ăn, giấc ngủ theo lịch sinh hoạt. Em sẽ demo tình huống một người làm ca đêm muốn tìm thời gian phù hợp để tập và theo dõi tiến độ trong tuần.”

### 0:35–1:00 · Đăng nhập và định hướng

**Thao tác**

1. Quay form đăng nhập trống khoảng 3 giây. Dừng quay để đăng nhập bằng tài khoản thử.
2. Quay tiếp tại **Tổng quan**. Chỉ lần lượt **Kỷ luật**, **Nhật ký**, **Nhắc lịch** và **Cá nhân** ở thanh điều hướng, sau đó chạm **Cá nhân**.

**Lời thoại.** “Sau khi đăng nhập, người dùng thấy tổng kết tuần. Các phần còn lại được chia theo việc cần làm. Em sẽ vào Cá nhân để khai báo lịch làm việc trước.”

### 1:00–2:00 · Hồ sơ và ca làm qua đêm

**Thao tác**

1. Vào **Cá nhân → Hồ sơ & Lịch → Hồ sơ**. Cuộn qua mục tiêu, mức vận động, số buổi, thời lượng và giờ ngủ mong muốn. Có thể đổi một giá trị mẫu rồi bấm **Lưu hồ sơ** để cho thấy thao tác lưu.
2. Chuyển sang **Lịch bận**. Nếu đã chuẩn bị ca, chạm vào ca để xem giờ và thời gian đi lại. Nếu chưa có, chọn **Thêm khoảng bận → Ca làm việc**, nhập tên `Ca đêm demo`, ngày bắt đầu, giờ `22:00–06:00` và 20 phút đi lại mỗi chiều.
3. Dừng một nhịp ở dòng **Kết thúc vào ngày hôm sau**. Nếu vừa tạo hoặc chỉnh ca, chọn **Lưu khoảng lịch** và giữ màn hình ở mục vừa lưu.

**Lời thoại.** “Người dùng đặt mục tiêu, thời lượng tập có thể dành ra và giờ nghỉ. Ở đây ca bắt đầu lúc 10 giờ tối và kết thúc lúc 6 giờ sáng hôm sau. Ứng dụng dùng cả ca làm, thời gian đi lại và giờ ngủ để xác định khoảng rảnh.”

### 2:00–2:45 · Gợi ý môn tập và bữa ăn

**Thao tác**

1. Ở thanh trên cùng của **Hồ sơ và lịch**, chọn biểu tượng **Xem gợi ý**. Trên Web có thể rê chuột lên biểu tượng để thấy tên nút.
2. Giữ hình ở một thẻ **Gợi ý môn tập**, chỉ vào câu giải thích. Cuộn đến **Gợi ý món ăn** và chỉ vào thời gian chuẩn bị hoặc chi phí.
3. Đọc lý do của mục thật sự xuất hiện trên màn hình. Nếu thiếu gợi ý món ăn, dùng **Xem lại hồ sơ** để kiểm tra xác nhận dị ứng và ngân sách đã lưu. Nếu thấy **Hồ sơ đang dùng lịch thủ công**, chọn **Mở lịch tuần** và chuyển sang cảnh tự thêm hoạt động. Có thể quay phần gợi ý bằng một hồ sơ thử đủ điều kiện riêng.

**Lời thoại.** “Ứng dụng lọc danh mục theo thông tin người dùng cung cấp, chẳng hạn thời gian rảnh, thiết bị sẵn có, ngân sách và thông tin dị ứng. Trên mỗi thẻ có lý do để người dùng cân nhắc trước khi chọn.”

### 2:45–4:05 · Tạo lịch tuần, duyệt lịch và xem lời nhắc

**Thao tác**

1. Vào **Kỷ luật → Lịch tuần**. Nếu tuần hiện tại còn ít thời gian, bấm mũi tên **Tuần sau** ở góc phải của khung ngày rồi chạm **Tạo lịch nháp**. Nếu tuần đó đã có lịch duyệt, chạm **Chỉnh lịch** rồi chọn **Tạo lại gợi ý** khi cần.
2. App chọn ngày có hoạt động gợi ý nếu ngày đang xem chưa có mục mới. Ngay dưới tên hoạt động, chọn **Đổi giờ** sang khoảng trống đã thử trước hoặc **Khóa mục** để giữ giờ. Nếu một mục đang khóa, chọn **Mở khóa** để sửa. Giữ màn hình ở thẻ hoạt động sau khi chỉnh.
3. Chạm **Duyệt lịch** và chờ trạng thái **Đã duyệt**. Nếu một mục báo trùng hoặc đã tới giờ, chọn khung khác trong tương lai rồi duyệt lại. Nếu lịch đã được chỉnh ở nơi khác, **Tải lịch mới** mở bước xác nhận trước khi bỏ bản nháp và tải lại.
4. Chuyển sang **Nhắc lịch**. Chỉ vào **Nhắc lịch từ lịch đã duyệt** và **Giờ yên lặng**. Nếu cần, bật **Bật nhắc lịch từ lịch đã duyệt** và cấp quyền thông báo cho app thử. Có thể quay **Gửi thử thông báo** nếu đã chạy thử trước. Lời nhắc phát mẫu chỉ minh họa nội dung thông báo. Ca thử nhận nhắc theo giờ của một mục đã duyệt là bước kiểm thử riêng.

**Khi hồ sơ dùng lịch thủ công.** Bấm **Thêm hoạt động**, chọn loại **Vận động**, nhập `Đi bộ sau ca`, chọn ngày và một giờ rảnh trong tương lai. Bấm **Giữ trong bản nháp**, kiểm tra giờ trên thẻ rồi **Duyệt lịch**. Nói rằng hồ sơ này tự đặt lịch theo nhu cầu của người dùng. Các bước xem lịch đã duyệt và nhắc lịch giống như trên.

**Lời thoại.** “Từ khoảng rảnh, HealthyLife tạo một lịch nháp. Em có thể đổi giờ hoặc khóa một mục, rồi duyệt khi đã thấy phù hợp. Sau khi duyệt, các mục sắp tới đủ điều kiện được đưa vào danh sách nhắc. Người dùng có thể đặt giờ yên lặng theo lịch sinh hoạt của mình.”

### 4:05–4:45 · Ghi nhận thói quen

**Thao tác**

1. Vào **Kỷ luật → Thói quen** và chọn hôm nay. Nếu chưa tạo dữ liệu mẫu, bấm **Thêm thói quen**, nhập `Uống nước sau khi thức dậy`, chọn **Hằng ngày** và lưu.
2. Trên thẻ thói quen, chọn **Đánh dấu đã làm**. Mở thẻ để xem lịch tuần và **Chuỗi duy trì**. Nếu lượt đã được ghi trong khi tập quay, dùng thói quen thử khác để quay lại nút đánh dấu.

**Lời thoại.** “Mỗi ngày đến lịch, em có thể đánh dấu đã làm hoặc ghi lý do bỏ qua. Phần chi tiết hiển thị kết quả từng ngày và chuỗi duy trì theo lịch của thói quen.”

### 4:45–6:45 · Ghi nhật ký ngủ, buổi tập và bữa ăn

Quay ba đoạn riêng, mỗi đoạn khoảng 35–45 giây.

**Giấc ngủ**

1. Vào **Nhật ký → Giấc ngủ → Ghi giấc ngủ**. Chọn một khoảng đã kết thúc, ví dụ `08:00–14:30` vào một ngày trước đó trong tuần đang demo. Chọn mức tỉnh táo, ví dụ 4/5, rồi bấm **Lưu nhật ký ngủ**. Nếu chọn khoảng qua đêm, kiểm tra ngày thức thuộc hôm sau trước khi lưu.
2. Hiện bản ghi vừa lưu và chuyển sang **Lịch sinh hoạt 24h** để xem các khung giờ.

> “Người dùng tự nhập thời gian ngủ, thức dậy và mức tỉnh táo. Người làm ca đêm có thể ghi giấc ngủ ban ngày và xem lại trên lịch 24 giờ.”

**Vận động**

1. Vào **Nhật ký → Vận động**, chọn **Đi bộ**. Để demo vị trí, cấp quyền khi ứng dụng hỏi, rồi quay ở nơi có tín hiệu. Bấm **Bắt đầu → Tạm dừng → Tiếp tục → Dừng → Lưu buổi tập**. Để **Lưu tuyến đường** ở trạng thái tắt. Chờ vài giây giữa các lần bấm để thấy thời lượng và trạng thái phiên.
2. Nếu đang quay trong nhà hoặc vị trí không sẵn sàng, chọn luồng nhập tay. Nhập thời lượng đã tập, ví dụ 15 phút, rồi bấm **Lưu nhật ký thủ công**. Cho thấy bản ghi vừa xuất hiện. Nếu quay phiên vị trí mà quãng đường vẫn bằng 0 m, đọc đúng kết quả trên màn hình.

> “Em có thể ghi buổi đi bộ ngay trong lúc tập hoặc nhập lại thời lượng sau khi tập xong. Nhật ký cho thấy buổi tập được ghi theo cách nào.”

**Bữa ăn**

1. Vào **Nhật ký → Bữa ăn**, nhập ở **Tên món bạn xác nhận đã ăn**, ví dụ `Cơm gà và rau luộc`. Bấm **Chụp ảnh bữa ăn**, cấp quyền camera nếu được hỏi, chụp món mẫu rồi chọn dùng ảnh.
2. Bấm **Lưu nhật ký bữa ăn**. Giữ hình ở bản ghi đã lưu và ảnh đính kèm. Để minh họa mất mạng, quay một clip riêng. Mở màn hình và chụp ảnh lúc còn mạng, ngắt mạng ngay trước khi lưu. Nếu xuất hiện trạng thái chờ gửi, bật mạng lại, chọn **Đồng bộ nhật ký** hoặc nút thử đồng bộ ảnh đang chờ, rồi kiểm tra bản ghi. Dùng cảnh lưu có mạng nếu không tái hiện được ca này.

> “Người dùng xác nhận tên món và có thể đính kèm ảnh đã chụp. Trên Android, nhật ký bữa ăn có thể lưu trên máy để gửi lại khi có mạng.”

### 6:45–7:35 · Tổng kết tuần

**Thao tác**

1. Về **Tổng quan**. Dùng mũi tên đổi tuần nếu cần, kiểm tra khoảng ngày khớp với bản ghi mẫu. Nếu số liệu cũ còn hiển thị, làm mới màn hình và đợi tải xong.
2. Cuộn chậm qua **Kết quả thói quen**, vận động, giấc ngủ và bữa ăn. Chọn một số liệu thật sự có trên màn hình, liên hệ với một thao tác vừa quay. Ví dụ chỉ vào thời lượng đi bộ đã lưu hoặc số lượt hoàn thành thói quen.
3. Mở phần **Chi tiết từng thói quen trong tuần**. Chỉ một ngày đã ghi và một ngày **Chưa ghi nhận** nếu có.

**Lời thoại.** “Tổng kết gom các bản ghi theo tuần. Em có thể xem những buổi tập, giấc ngủ và thói quen mình đã ghi. Ngày chưa có dữ liệu được hiển thị là chưa ghi nhận. Các số liệu dùng để theo dõi thói quen.”

### 7:35–8:15 · Bản Web

**Thao tác.** Chuyển sang đoạn quay Chrome. Mở **Tổng quan** ở cùng tuần. Nếu dùng cùng tài khoản thử và bản ghi đã đồng bộ, chỉ vào một bản ghi xuất hiện trên cả hai nền tảng. Mở **Nhật ký → Giấc ngủ** để thấy phần nhật ký ở bên trái và lịch sinh hoạt 24 giờ ở bên phải.

**Lời thoại.** “Đây là bản Web của HealthyLife. Khi mở rộng cửa sổ, phần nhật ký và lịch 24 giờ có thể hiển thị cạnh nhau. Người dùng có thể xem lại dữ liệu đã đồng bộ của tài khoản khi chuyển thiết bị.”

### 8:15–9:15 · Kiến trúc, đóng góp và minh chứng

1. Mở phần công nghệ trong [đề cương](HealthyLife_Nhom06_De_cuong.md#6-công-nghệ-sử-dụng) hoặc để một hình đơn giản trên màn hình với bốn tên **Flutter**, **Firebase Authentication**, **Supabase** và **SQLite**. Trình bày mỗi công nghệ một ý.

   > “Nhóm dùng Flutter cho Android và Web. Firebase Authentication xử lý đăng nhập. Supabase lưu hồ sơ, lịch và nhật ký theo tài khoản, cùng ảnh bữa ăn trong kho riêng tư. SQLite trên Android giữ dữ liệu chờ gửi khi mất kết nối.”

   Nếu muốn cho thấy quyền riêng tư ngay trong app, quay vùng **Cá nhân → Tài khoản → Quyền riêng tư & Dữ liệu cá nhân**. Chỉ vào **Xuất dữ liệu của tôi** và **Xóa tài khoản và dữ liệu**. Dừng ở màn hình này để giữ tài khoản demo cho các lần quay sau.

2. Chiếu [minh chứng đóng góp](CONTRIBUTION_EVIDENCE.md) hoặc đọc theo bảng dưới. Nếu báo cáo cá nhân, dành thêm một câu cho phần bạn thực hiện và cách nó nối với các phần của nhóm.

   | Thành viên | Phần phụ trách để giới thiệu |
   | --- | --- |
   | Nguyễn Thế Trưởng | Đăng nhập, hồ sơ, lập lịch tuần và tích hợp |
   | Phương Văn Đức | Thói quen, nhật ký ngủ và nhắc lịch |
   | Hàn Hoàng Hà | Dữ liệu và quyền truy cập, đồng bộ, nhật ký vận động và quyền riêng tư |
   | Nguyễn Đăng Đại | Danh mục, gợi ý, nhật ký bữa ăn và tổng kết tuần |

3. Cho thấy [báo cáo kiểm thử](ACCEPTANCE_TEST_REPORT.md) và [ảnh demo Android/Web](demo/README.md). Bản sửa Lịch tuần và Gợi ý đạt **245/245 ca tự động**, phân tích tĩnh không báo vấn đề, build thành công cho Web và mở được trên Redmi 12 5G. Báo cáo ngày 27/11 ghi số ca của đợt đo trước. Nếu cần quay terminal minh chứng cho bản vừa quay, chạy các lệnh này từ `nhom06-65ktpm/src` rồi ghi đoạn kết quả.

   ```powershell
   git log -1 --oneline
   flutter analyze --no-pub
   flutter test --no-pub
   ```

4. Nêu phần còn cần nghiệm thu nếu báo cáo đánh giá chất lượng. Danh sách issue đã đóng trên GitHub. Hồ sơ kiểm thử vẫn còn các mục về nhắc lịch theo giờ trên Android thật, truy cập chéo bằng ba tài khoản A/B/C và thu hồi quyền camera/GPS. Chỉ đọc kết quả bạn có thể dẫn lại. Nếu đã chạy bổ sung sau đó, dùng kết quả mới và ghi rõ thiết bị hoặc tài khoản thử.

### 9:15–9:35 · Kết video

**Trên màn hình.** Trở lại **Tổng quan** của HealthyLife hoặc tên dự án trên trang đầu.

**Lời thoại.** “Qua tình huống người làm ca đêm, nhóm em đã minh họa cách khai báo lịch sinh hoạt, nhận gợi ý, duyệt lịch, ghi nhật ký và xem lại tiến độ. Phần minh chứng có hình ảnh trên Android thật và Web, cùng kết quả kiểm thử trong kho dự án. Em cảm ơn thầy đã theo dõi.”

## 3. Khi một cảnh không chạy như lúc tập

| Tình huống | Xử lý ngay khi quay |
| --- | --- |
| Đăng nhập lâu hoặc tài khoản thử chưa có quyền | Dừng clip, kiểm tra kết nối và quyền tài khoản, sau đó quay lại từ màn hình đã đăng nhập. |
| Lịch không ra gợi ý | Kiểm tra hồ sơ đã lưu, múi giờ, ca làm, khung ngủ và tuần đang xem. Nếu vẫn thiếu chỗ, minh họa **Thêm hoạt động** hoặc **Lịch thủ công** và nói rõ tình huống đang trình bày. |
| Thông báo chưa xuất hiện | Quay màn hình cấu hình và xem trước lời nhắc. Dùng cảnh nhận thông báo thật nếu đã ghi được trong lần chạy thử. |
| GPS yếu hoặc camera chưa sẵn sàng | Dùng **Lưu nhật ký thủ công** ở Vận động. Với Bữa ăn, lưu tên món rồi dùng một ảnh demo đã có để minh họa phần ảnh. |
| Tổng quan trống hoặc bản Web chưa thấy dữ liệu | Kiểm tra khoảng ngày, tải lại và xác nhận bản ghi đã đồng bộ. Nếu cần chèn ảnh minh chứng, ghi chú **Ảnh demo đã chụp trước** ngay trên video. |

## 4. Ghép và kiểm tra video trước khi nộp

- [ ] Ghép theo thứ tự giới thiệu → Android → Web → công nghệ và kiểm thử → kết. Thêm nhãn ngắn **Android thật** và **Web** khi chuyển nền tảng.
- [ ] Phát lại đầu, giữa và cuối video bằng tai nghe. Kiểm tra cỡ chữ, tiếng đều, không lộ email cá nhân, mật khẩu, thông báo riêng, tọa độ hoặc dữ liệu sức khỏe thật.
- [ ] Kiểm tra lời thoại khớp màn hình, nhất là lịch nháp so với lịch đã duyệt, ảnh đang chờ gửi so với ảnh đã đồng bộ và số ca thử của đúng bản mã nguồn.
- [ ] Xuất MP4 nếu lớp chưa quy định định dạng. Có thể dùng 1080p, 30 khung hình/giây và tên `Nhom06_65KTPM_HealthyLife_BaoCao.mp4`. Mở tệp xuất ra để chắc rằng cả hình và tiếng đều phát được.

## Bản rút gọn 5 phút

| Thời lượng | Cảnh giữ lại |
| --- | --- |
| 0:00–0:25 | Tên nhóm, bài toán người làm ca đêm, chuyển qua đăng nhập. |
| 0:25–1:20 | Cảnh ca `22:00–06:00` đã lưu và một thẻ gợi ý có lý do. |
| 1:20–2:25 | Tạo lịch nháp, đổi giờ hoặc khóa một mục, duyệt và mở Nhắc lịch. |
| 2:25–3:30 | Đánh dấu thói quen, cho thấy một bản ghi ngủ hoặc vận động, lưu bữa ăn có ảnh. |
| 3:30–4:25 | Tổng kết tuần trên Redmi và một đoạn ngắn bố cục hai cột trên Chrome. |
| 4:25–5:00 | Công nghệ, số ca kiểm thử đã chạy, phần nghiệm thu còn lại và lời kết. |
