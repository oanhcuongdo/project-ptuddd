import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/data/ai/parsers/menu_response_parser.dart';

void main() {
  Map<String, dynamic> rec(String name, {String how = 'size M, 30% đường, ít đá'}) => {
        'menu_item_name': name,
        'how_to_order': how,
        'reason_tip_codes': ['less_sugar_drink', 'less_ice', 'skip_topping'],
      };

  test('JSON hợp lệ -> tối đa 2 mã lý do mỗi đề xuất', () {
    final parsed = MenuResponseParser.parse(jsonEncode({
      'is_menu': true,
      'recommendations': [rec('Trà xanh'), rec('Trà đào')],
    }));
    expect(parsed.isMenu, isTrue);
    expect(parsed.recommendations, hasLength(2));
    expect(parsed.recommendations.first.menuItemName, 'Trà xanh');
    expect(parsed.recommendations.first.tipCodes, hasLength(2));
  });

  test('is_menu = false -> không có đề xuất', () {
    final parsed = MenuResponseParser.parse(jsonEncode({
      'is_menu': false,
      'recommendations': [rec('Trà xanh')],
    }));
    expect(parsed.isMenu, isFalse);
    expect(parsed.recommendations, isEmpty);
  });

  test('how_to_order dài quá 80 ký tự bị cắt và thêm dấu …', () {
    final parsed = MenuResponseParser.parse(jsonEncode({
      'is_menu': true,
      'recommendations': [rec('Trà sữa', how: 'x' * 120)],
    }));
    final how = parsed.recommendations.single.howToOrder;
    expect(how.length, 80);
    expect(how.endsWith('…'), isTrue);
  });

  test('tối đa 3 đề xuất, bỏ đề xuất không có tên', () {
    final parsed = MenuResponseParser.parse(jsonEncode({
      'is_menu': true,
      'recommendations': [rec(''), rec('A'), rec('B'), rec('C'), rec('D')],
    }));
    expect(parsed.recommendations.map((r) => r.menuItemName), ['A', 'B', 'C']);
  });

  test('không phải JSON -> FormatException', () {
    expect(() => MenuResponseParser.parse('not json'), throwsFormatException);
  });
}
