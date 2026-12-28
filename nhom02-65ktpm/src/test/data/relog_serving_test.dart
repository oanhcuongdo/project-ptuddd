import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/application/confirm_and_save_meal.dart';
import 'package:nutritrack_ai/application/relog_meal.dart';
import 'package:nutritrack_ai/application/tip_resolver.dart';
import 'package:nutritrack_ai/data/firestore/firestore_favorite_repository.dart';
import 'package:nutritrack_ai/domain/entities/food_item.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/entities/tip.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/rules/weekly_stats.dart';

import '../helpers/fixtures.dart';

class _NoTips extends Fake implements TipResolver {
  @override
  List<TipSnapshot> forManualItem(FoodItem item) => const [];
}

class _UnusedSave extends Fake implements ConfirmAndSaveMeal {}

void main() {
  FoodItem relog(FoodItem item) {
    final saved = FirestoreFavoriteRepository.itemToMap(item);
    return RelogMeal(_UnusedSave(), _NoTips())
        .toItem(FirestoreFavoriteRepository.favoriteFromMap('id', saved));
  }

  test('Ăn lại ly giảm đường vẫn tính là lượt gọi giảm đường, chưa rõ độ ngọt', () {
    final item = relog(sugaryDrink().copyWith(
      serving: const Serving(size: DrinkSize.large, sugar: SugarChoice.thirty),
      knownLevels: {LevelAttribute.carb},
    ));
    expect(item.serving.size, DrinkSize.large);
    expect(item.serving.sugar, SugarChoice.thirty);
    final stats = WeeklyStats.compute([
      meal(vn(2026, 11, 30), [item]),
    ], DateTime.utc(2026, 11, 30));
    expect(stats.lessSugarDrinks, 1);
    expect(stats.unratedDrinks, 1);
    expect(stats.sugaryDrinks, 0);
  });

  test('Món hay ăn lưu từ bản cũ không có cách gọi vẫn đọc được', () {
    final old = FirestoreFavoriteRepository.itemToMap(sugaryDrink())..remove('serving');
    final favorite = FirestoreFavoriteRepository.favoriteFromMap('id', old);
    expect(favorite.serving.portion, Portion.one);
    expect(favorite.serving.reducedSugar, isNull);
  });

  test('Món ăn chỉ giữ khẩu phần khi ăn lại', () {
    final item = relog(food().copyWith(serving: const Serving(portion: Portion.half)));
    expect(item.serving.portion, Portion.half);
    expect(item.serving.reducedSugar, isNull);
  });
}
