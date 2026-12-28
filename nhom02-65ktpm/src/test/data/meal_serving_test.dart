import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/data/firestore/firestore_meal_repository.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/enums.dart';

import '../helpers/fixtures.dart';

void main() {
  test('Giữ lựa chọn của từng món, không tự đổi độ ngọt khi yêu cầu 30%', () {
    final original = meal(vn(2026, 11, 23), [
      sugaryDrink().copyWith(
        serving: const Serving(size: DrinkSize.medium, sugar: SugarChoice.thirty),
        knownLevels: {LevelAttribute.sugar},
      ),
      food().copyWith(
        serving: const Serving(portion: Portion.half),
        knownLevels: {},
      ),
      sugaryDrink().copyWith(serving: const Serving(reducedSugar: true)),
    ]);
    final data = FirestoreMealRepository.mealToMap(original);
    final items = FirestoreMealRepository.mealFromMap('lunch', data).items;
    expect(items[0].serving.size, DrinkSize.medium);
    expect(items[0].serving.sugar, SugarChoice.thirty);
    expect(items[0].serving.hasReducedSugar, isTrue);
    expect(items[0].levels.sugar, Level.high);
    expect(items[0].knows(LevelAttribute.sugar), isTrue);
    expect(items[0].knows(LevelAttribute.veg), isFalse);
    expect(items[1].serving.portion, Portion.half);
    expect(items[1].knows(LevelAttribute.veg), isFalse);
    expect(items[2].serving.hasReducedSugar, isTrue);
    expect(items[2].serving.sugar, SugarChoice.unknown);
  });

  test('Dữ liệu cũ không có bằng chứng đã gọi giảm đường', () {
    final old = FirestoreMealRepository.mealFromMap('old', {
      'items': [
        {
          'category': 'drink',
          'levels': {'sugar': 'low'},
        },
        {'category': 'drink', 'confidence': 'low', 'serving': 'invalid'},
      ],
    });
    expect(old.items.first.knows(LevelAttribute.sugar), isTrue);
    expect(old.items.first.serving.hasReducedSugar, isFalse);
    expect(old.items.last.knows(LevelAttribute.sugar), isFalse);
    expect(old.items.last.serving.reducedSugar, isNull);
  });

  test('Sửa loại món giữ khẩu phần, loại bỏ mọi lựa chọn của đồ uống', () {
    final item = sugaryDrink().copyWith(
      serving: const Serving(portion: Portion.half, size: DrinkSize.large, sugar: SugarChoice.zero),
    );
    final changed = item.copyWith(category: FoodCategory.dessert).serving;
    expect(changed.portion, Portion.half);
    expect(changed.sugar, SugarChoice.unknown);
    expect(changed.size, DrinkSize.unknown);
    expect(changed.reducedSugar, isNull);
  });
}
