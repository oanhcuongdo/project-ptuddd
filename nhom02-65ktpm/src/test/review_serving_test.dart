import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/application/confirm_and_save_meal.dart';
import 'package:nutritrack_ai/application/tip_resolver.dart';
import 'package:nutritrack_ai/domain/entities/food_item.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/entities/tip.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/presentation/screens/review/review_controller.dart';

import 'helpers/fixtures.dart';

class _NoTips extends Fake implements TipResolver {
  @override
  List<TipSnapshot> afterEdit(FoodItem item) => const [];
}

class _UnusedSave extends Fake implements ConfirmAndSaveMeal {}

void main() {
  ReviewController review(FoodItem item) {
    final controller = ReviewController(
      items: [item],
      inputMethod: InputMethod.photo,
      fromAi: true,
      tips: _NoTips(),
      save: _UnusedSave(),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  test('Thay công thức bỏ dự đoán cũ, đổi cỡ ly giữ độ ngọt đã xác nhận', () {
    final controller = review(sugaryDrink());
    final entry = controller.entries.single;
    expect(entry.item.knows(LevelAttribute.sugar), isTrue);
    controller.setServing(entry, const Serving(sugar: SugarChoice.thirty));
    expect(entry.item.knows(LevelAttribute.sugar), isFalse);
    expect(entry.item.knows(LevelAttribute.carb), isTrue);
    expect(entry.item.serving.hasReducedSugar, isTrue);
    controller.setLevel(entry, LevelAttribute.sugar, Level.medium);
    controller.setServing(entry, entry.item.serving.copyWith(size: DrinkSize.small));
    expect(entry.item.knows(LevelAttribute.sugar), isTrue);
    expect(entry.item.levels.sugar, Level.medium);
    controller.setServing(entry, entry.item.serving.withReduction(false));
    expect(entry.item.serving.hasReducedSugar, isFalse);
    // Trở lại công thức gốc: dùng đánh giá ban đầu, không dùng mức của ly 30%.
    expect(entry.item.knows(LevelAttribute.sugar), isTrue);
    expect(entry.item.levels.sugar, Level.high);
    controller.setServing(entry, entry.item.serving.copyWith(sugar: SugarChoice.thirty));
    expect(entry.item.levels.sugar, Level.medium);
    controller.setServing(entry, entry.item.serving.copyWith(sugar: SugarChoice.fifty));
    expect(entry.item.knows(LevelAttribute.sugar), isFalse);
  });

  test('Chọn 100%, hoặc bấm nhầm Giảm đường rồi đổi lại, vẫn là đồ uống ngọt', () {
    for (final back in [
      const Serving(sugar: SugarChoice.regular),
      const Serving(reducedSugar: false),
      const Serving(),
    ]) {
      final controller = review(sugaryDrink());
      final entry = controller.entries.single;
      controller.setServing(entry, back);
      expect(entry.item.knows(LevelAttribute.sugar), isTrue);
      controller.setServing(entry, const Serving(reducedSugar: true));
      expect(entry.item.knows(LevelAttribute.sugar), isFalse);
      controller.setServing(entry, back);
      expect(entry.item.knows(LevelAttribute.sugar), isTrue);
      expect(entry.item.levels.sugar, Level.high);
    }
  });

  test('Đổi công thức không tự xác nhận món AI chưa chắc chắn', () {
    final controller = review(sugaryDrink().copyWith(confidence: Confidence.low));
    final entry = controller.entries.single;
    controller.setServing(entry, const Serving(sugar: SugarChoice.thirty));
    controller.setServing(entry, const Serving(sugar: SugarChoice.regular));
    expect(LevelAttribute.values.any(entry.item.knows), isFalse);
  });

  test('Ly giảm đường đổi thành món tráng miệng thì lấy lại độ ngọt ban đầu', () {
    final controller = review(sugaryDrink());
    final entry = controller.entries.single;
    controller.setServing(entry, const Serving(sugar: SugarChoice.thirty));
    controller.setCategory(entry, FoodCategory.dessert);
    expect(entry.item.knows(LevelAttribute.sugar), isTrue);
    expect(entry.item.levels.sugar, Level.high);
  });
}
