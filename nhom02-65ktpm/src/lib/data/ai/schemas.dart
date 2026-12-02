import 'package:firebase_ai/firebase_ai.dart';

import '../../core/constants/app_config.dart';
import '../../domain/enums.dart';

/// JSON schema (structured output) cho Gemini.
///
/// Mức độ, loại món và độ tin cậy là ENUM ngắn, nên Gemini chỉ trả về giá trị
/// nằm trong danh sách cho phép.
///
/// Mã gợi ý KHÔNG đặt thành enum và các mảng KHÔNG đặt giới hạn số phần tử:
/// Gemini từ chối schema có quá nhiều tổ hợp ("too many states for serving")
/// khi enum dài nằm lồng trong mảng có giới hạn. Thay vào đó:
/// - Danh sách mã được phép nằm trong system instruction (PromptBuilder).
/// - Parser cắt số món / số mã theo AppConfig.
/// - TipSelector.resolve bỏ mã không có trong thư viện (phòng AI "bịa" mã).
class AiSchemas {
  AiSchemas._();

  static Schema _level(String description) =>
      Schema.enumString(enumValues: Level.wireValues, description: description);

  static Schema _tipCodes(String description) =>
      Schema.array(items: Schema.string(), description: description);

  /// Schema cho quét món (ảnh) và nhập tên món (văn bản).
  ///
  /// ```
  /// { recognized: bool,
  ///   items: [] { name, category, sugar_level, fat_level, carb_level,
  ///               veg_level, protein_level, energy_level,
  ///               tip_codes[], short_note, confidence } }
  /// ```
  static Schema mealAnalysis() {
    final item = Schema.object(
      properties: {
        'name': Schema.string(description: 'Tên món bằng tiếng Việt'),
        'category': Schema.enumString(enumValues: FoodCategory.wireValues),
        'sugar_level': _level('Độ ngọt'),
        'fat_level': _level('Dầu mỡ'),
        'carb_level': _level('Tinh bột'),
        'veg_level': _level('Lượng rau'),
        'protein_level': _level('Lượng đạm'),
        'energy_level': _level('Mức năng lượng tổng thể'),
        'tip_codes': _tipCodes(
          'Tối đa ${AppConfig.maxTipsPerItem} mã, chỉ lấy trong danh sách gợi ý được phép',
        ),
        'short_note': Schema.string(
          description: 'Mô tả ngắn thành phần nhìn thấy, tối đa '
              '${AppConfig.shortNoteMaxLength} ký tự, không khuyên',
        ),
        'confidence': Schema.enumString(enumValues: ['high', 'low']),
      },
      propertyOrdering: [
        'name',
        'category',
        'sugar_level',
        'fat_level',
        'carb_level',
        'veg_level',
        'protein_level',
        'energy_level',
        'tip_codes',
        'short_note',
        'confidence',
      ],
    );

    return Schema.object(
      properties: {
        'recognized': Schema.boolean(description: 'Ảnh/tên có phải đồ ăn, đồ uống không'),
        'items': Schema.array(
          items: item,
          description: 'Tối đa ${AppConfig.maxItemsPerScan} món',
        ),
      },
      propertyOrdering: ['recognized', 'items'],
    );
  }

  /// Schema cho Gọi món thông minh (ảnh thực đơn).
  ///
  /// ```
  /// { is_menu: bool,
  ///   recommendations: [] { menu_item_name, how_to_order, reason_tip_codes[] } }
  /// ```
  static Schema menuAnalysis() {
    final recommendation = Schema.object(
      properties: {
        'menu_item_name': Schema.string(description: 'Đúng tên món trên thực đơn'),
        'how_to_order': Schema.string(
          description: 'Cách gọi món ngắn gọn, tối đa ${AppConfig.howToOrderMaxLength} ký tự',
        ),
        'reason_tip_codes': _tipCodes('1–2 mã, chỉ lấy trong danh sách gợi ý được phép'),
      },
      propertyOrdering: ['menu_item_name', 'how_to_order', 'reason_tip_codes'],
    );

    return Schema.object(
      properties: {
        'is_menu': Schema.boolean(description: 'Ảnh có phải thực đơn không'),
        'recommendations': Schema.array(items: recommendation, description: 'Tối đa 3 món'),
      },
      propertyOrdering: ['is_menu', 'recommendations'],
    );
  }
}
