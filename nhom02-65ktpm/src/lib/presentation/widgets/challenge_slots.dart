import 'package:flutter/material.dart';

import '../../core/theme/level_colors.dart';
import '../../domain/enums.dart';
import 'food_art.dart';

/// Tiến độ thử thách tính theo từng ly hoặc từng bữa.
///
/// Thử thách "tối đa": hình màu là lượt đã dùng, hình viền là lượt còn lại.
/// Thử thách "ít nhất": hình màu là lượt đã đạt.
class ChallengeSlots extends StatelessWidget {
  const ChallengeSlots({
    super.key,
    required this.type,
    required this.target,
    required this.progress,
  });

  static const maxSlots = 7;

  final ChallengeType type;
  final int target;
  final int progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kind = switch (type) {
      ChallengeType.maxSugaryDrinks || ChallengeType.lessSugarOrders => FoodArtKind.drink,
      ChallengeType.vegMeals => FoodArtKind.leaf,
      ChallengeType.maxFriedMeals => FoodArtKind.snack,
    };
    final over = LevelColors.colorsOf(LevelTone.caution, Theme.of(context).brightness).background;
    final count = progress > target ? progress : target;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final width = ((constraints.maxWidth - gap * (count - 1)) / count).clamp(0.0, 64.0);
          return Row(
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                Container(
                  width: width,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i >= progress
                        ? scheme.surfaceContainer
                        : type.isMaxType
                            ? (i < target ? scheme.secondaryContainer : over)
                            : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FoodArt(kind, size: 34, muted: i >= progress),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
