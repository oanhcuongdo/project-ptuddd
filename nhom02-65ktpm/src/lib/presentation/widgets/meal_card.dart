import 'package:flutter/material.dart';

import '../../core/strings/app_strings.dart';
import '../../domain/entities/meal.dart';
import '../../domain/enums.dart';
import '../utils/formatters.dart';
import '../utils/serving_labels.dart';
import 'food_art.dart';
import 'level_chip.dart';

/// Thẻ tóm tắt một bữa ăn trong nhật ký.
class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.meal, this.onTap, this.showDate = false});

  final Meal meal;
  final VoidCallback? onTap;

  /// Hiện cả ngày (dùng ở Thùng rác / Trang chủ).
  final bool showDate;

  static IconData mealTypeIcon(MealType type) => switch (type) {
        MealType.breakfast => Icons.free_breakfast_outlined,
        MealType.lunch => Icons.lunch_dining_outlined,
        MealType.dinner => Icons.dinner_dining_outlined,
        MealType.snack => Icons.cookie_outlined,
      };

  static IconData inputMethodIcon(InputMethod method) => switch (method) {
        InputMethod.photo => Icons.photo_camera_outlined,
        InputMethod.menu => Icons.restaurant_menu,
        InputMethod.manual => Icons.edit_note,
        InputMethod.relog => Icons.replay,
      };

  /// Mức "nổi bật nhất" của một thuộc tính trong cả bữa (lấy mức cao nhất).
  /// Trả về null nếu còn món chưa rõ có thể cao hơn, tránh hiện "thấp" sai.
  Level? _maxLevel(LevelAttribute attribute) {
    Level? result;
    var hasUnknown = false;
    for (final item in meal.items) {
      if (!item.knows(attribute)) {
        hasUnknown = true;
        continue;
      }
      final level = item.levels.of(attribute);
      if (result == null || level.index > result.index) result = level;
    }
    return hasUnknown && result != Level.high ? null : result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = meal.items.map((item) => item.serving.describe(item.name)).join(', ');
    final when = showDate ? Formatters.dateTime(meal.eatenAt) : Formatters.time(meal.eatenAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FoodBadge(category: meal.items.firstOrNull?.category ?? FoodCategory.mainDish),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          names,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        Text(
                          '${AppStrings.mealType(meal.mealType)}, $when',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(inputMethodIcon(meal.inputMethod),
                      size: 18, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final attribute in const [
                    LevelAttribute.sugar,
                    LevelAttribute.fat,
                    LevelAttribute.veg,
                  ])
                    if (_maxLevel(attribute) case final level?)
                      LevelChip(attribute: attribute, level: level, compact: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
