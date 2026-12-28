/// Chuỗi của phân hệ Gọi món thông minh & Gợi ý theo mục tiêu.
class MenuStrings {
  MenuStrings._();

  static const sheetTitle = 'Gọi món thông minh';
  static const sheetSub = 'Chụp hoặc chọn ảnh thực đơn để xem gợi ý cho hôm nay';
  static const camera = 'Chụp thực đơn';
  static const gallery = 'Chọn ảnh thực đơn';
  static const gallerySub = 'Dùng ảnh có sẵn hoặc ảnh chụp màn hình đặt món';
  static const privacy = 'AI dùng ảnh thực đơn, mục tiêu và thống kê trong ngày nếu có. '
      'Ứng dụng không gửi số đo cơ thể hay tên các món đã ghi.';
  static const pickFailed = 'Không mở được ảnh thực đơn. Bạn thử chọn ảnh khác nhé.';
  static const title = 'Gọi món thông minh';
  static const analyzing = 'Đang đọc thực đơn...';
  static String resultHeader(String goal) => 'Gợi ý cho mục tiêu "$goal"';
  static const howToOrder = 'Cách gọi';
  static const why = 'Vì sao';
  static const preview = 'Xem trước món này';
  static const preparing = 'Đang chuẩn bị thông tin món...';
  static const notMenu = 'Ảnh này có vẻ không phải thực đơn. Bạn thử chụp lại rõ hơn nhé.';
  static const noSuggestion = 'Chưa tìm được món phù hợp trên thực đơn này.';
  static const scanAnother = 'Chọn thực đơn khác';
  static const today = 'Nhật ký hôm nay';

  // Thư viện gợi ý theo mục tiêu
  static const goalTipsEntry = 'Gợi ý theo mục tiêu';
  static const goalTipsEntrySub = 'Xem các thói quen nhỏ phù hợp với bạn';
  static String goalTipsTitle(String goal) => 'Gợi ý: $goal';
  static const generalGroup = 'Chung';
  static const tipsEmpty = 'Thư viện gợi ý chưa có dữ liệu. Hãy nạp tips bằng tools/seed_tips.';
}
