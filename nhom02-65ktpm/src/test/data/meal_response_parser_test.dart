import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/data/ai/parsers/meal_response_parser.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/tip_selector.dart';

import '../helpers/fixtures.dart';

Map<String, dynamic> validItem({String name = 'Trà sữa trân châu'}) => {
      'name': name,
      'category': 'drink',
      'sugar_level': 'high',
      'fat_level': 'medium',
      'carb_level': 'high',
      'veg_level': 'low',
      'protein_level': 'low',
      'energy_level': 'high',
      'tip_codes': ['less_sugar_drink', 'skip_topping'],
      'short_note': 'Đồ uống có trân châu và kem sữa',
      'confidence': 'high',
    };

void main() {
  group('MealResponseParser', () {
    test('JSON hợp lệ -> đọc đúng các trường', () {
      final parsed = MealResponseParser.parse(jsonEncode({
        'recognized': true,
        'items': [validItem()],
      }));
      expect(parsed.recognized, isTrue);
      expect(parsed.hasNoFood, isFalse);
      final item = parsed.items.single.item;
      expect(item.name, 'Trà sữa trân châu');
      expect(item.category, FoodCategory.drink);
      expect(item.levels.sugar, Level.high);
      expect(item.levels.veg, Level.low);
      expect(item.confidence, Confidence.high);
      expect(parsed.items.single.tipCodes, ['less_sugar_drink', 'skip_topping']);
    });

    test('thiếu trường mức độ -> dùng "vừa" và hạ confidence = low', () {
      final raw = validItem()..remove('fat_level');
      final parsed = MealResponseParser.parse(jsonEncode({'recognized': true, 'items': [raw]}));
      final item = parsed.items.single.item;
      expect(item.levels.fat, Level.medium);
      expect(item.confidence, Confidence.low);
    });

    test('giá trị enum lạ -> mặc định + confidence low', () {
      final raw = validItem()..['category'] = 'soup';
      final item = MealResponseParser.parse(jsonEncode({'recognized': true, 'items': [raw]}))
          .items
          .single
          .item;
      expect(item.category, FoodCategory.mainDish);
      expect(item.confidence, Confidence.low);
    });

    test('món không có tên bị bỏ qua', () {
      final parsed = MealResponseParser.parse(jsonEncode({
        'recognized': true,
        'items': [validItem(name: '  '), validItem(name: 'Phở bò')],
      }));
      expect(parsed.items.map((p) => p.item.name), ['Phở bò']);
    });

    test('recognized = false -> không có món, chuyển sang nhập thủ công', () {
      final parsed = MealResponseParser.parse(jsonEncode({
        'recognized': false,
        'items': [validItem()],
      }));
      expect(parsed.items, isEmpty);
      expect(parsed.hasNoFood, isTrue);
    });

    test('items rỗng -> hasNoFood', () {
      final parsed = MealResponseParser.parse('{"recognized": true, "items": []}');
      expect(parsed.hasNoFood, isTrue);
    });

    test('chuỗi không phải JSON -> FormatException', () {
      expect(() => MealResponseParser.parse('Xin lỗi, tôi không chắc'), throwsFormatException);
    });

    test('JSON không phải object -> FormatException', () {
      expect(() => MealResponseParser.parse('[1, 2, 3]'), throwsFormatException);
    });

    test('bỏ code fence ```json nếu có', () {
      final parsed = MealResponseParser.parse(
          '```json\n${jsonEncode({'recognized': true, 'items': [validItem()]})}\n```');
      expect(parsed.items, hasLength(1));
    });

    test('tối đa 5 món, cắt short_note dài quá 100 ký tự', () {
      final longNote = validItem()..['short_note'] = 'a' * 150;
      final parsed = MealResponseParser.parse(jsonEncode({
        'recognized': true,
        'items': [for (var i = 0; i < 7; i++) longNote],
      }));
      expect(parsed.items, hasLength(5));
      expect(parsed.items.first.item.shortNote.length, 100);
    });

    test('mã gợi ý lạ bị loại khi ghép với thư viện tips', () {
      final raw = validItem()..['tip_codes'] = ['made_up_code', 'less_sugar_drink'];
      final parsed = MealResponseParser.parse(jsonEncode({'recognized': true, 'items': [raw]}));
      final p = parsed.items.single;
      final library = {
        'less_sugar_drink': tip('less_sugar_drink',
            appliesTo: {'category': ['drink']}, priority: 10),
      };
      final tips = TipSelector.resolve(
        aiCodes: p.tipCodes,
        library: library,
        goal: Goal.weightLoss,
        category: p.item.category,
        levels: p.item.levels,
      );
      expect(tips.map((t) => t.code), ['less_sugar_drink']);
    });
  });
}
