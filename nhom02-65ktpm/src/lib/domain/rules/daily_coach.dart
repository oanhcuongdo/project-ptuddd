import '../entities/food_item.dart';
import '../entities/serving.dart';
import '../entities/user_profile.dart';
import '../enums.dart';
import 'daily_nutrition.dart';

/// Chọn gợi ý từ các quy tắc cục bộ, kể cả khi mất mạng.
/// Mục tiêu do người dùng chọn luôn được ưu tiên hơn số đo.
class DailyCoach {
  const DailyCoach(this.day, this.goal, this.profile);

  final DailyNutrition day;
  final Goal goal;
  final NutritionProfile profile;

  bool get _gain =>
      goal == Goal.balanced &&
      profile.weightKg != null &&
      profile.targetWeightKg != null &&
      profile.targetWeightKg! > profile.weightKg!;
  bool get _lighter =>
      goal == Goal.weightLoss ||
      (goal == Goal.balanced &&
          profile.weightKg != null &&
          profile.targetWeightKg != null &&
          profile.targetWeightKg! < profile.weightKg!);

  /// Lý do và ví dụ món Việt có thể đổi ngay tại trang chủ.
  ({String reason, List<String> ideas}) get nextMeal {
    final reasons = <String>[
      if (day.sweets > 0) day.sweetHistory,
      if (day.highFatMeals > 0) 'Có ${day.highFatMeals} bữa được đánh giá nhiều dầu mỡ.',
      if (day.lowVegMeals > 0) 'Có ${day.lowVegMeals} bữa chính ít rau.',
      if (day.lowProteinMeals > 0) 'Có ${day.lowProteinMeals} bữa chính ít đạm.',
    ];
    final focus = switch (goal) {
      Goal.lessSugar => 'Thử dùng nước lọc hoặc trà không thêm đường cùng bữa ăn.',
      _ when _gain =>
        'Theo mục tiêu tăng cân của bạn, có thể kèm thêm bữa phụ như sữa chua và hạt.',
      _ when _lighter => 'Chọn phần vừa sức ăn, thêm rau và một món đạm.',
      _ when profile.activity == ActivityLevel.high =>
        'Nếu đói sau khi vận động, bạn có thể thêm một bữa phụ như chuối và sữa chua.',
      _ when day.sweets > 0 => 'Thử dùng nước lọc cùng bữa tới.',
      _ => 'Bạn có thể kết hợp rau, món đạm và cơm hoặc bún.',
    };
    final reason = [
      if (day.mealCount == 0) 'Hôm nay bạn chưa ghi bữa nào.',
      ...reasons.take(2),
      focus,
    ].join(' ');
    final ideas = switch (day) {
      _ when day.highFatMeals > 0 || _lighter => const [
        'Cơm, cá hấp và canh cải',
        'Phở gà thêm rau thơm',
        'Cơm, đậu phụ và rau luộc',
      ],
      _ when day.lowProteinMeals > 0 || _gain || profile.activity == ActivityLevel.high => const [
        'Cơm, trứng, đậu phụ và rau xào',
        'Bún bò thêm rau',
        'Cơm gà và canh bí đỏ',
      ],
      _ when day.lowVegMeals > 0 => const [
        'Bún thịt nướng thêm rau sống',
        'Cơm, cá kho và canh rau ngót',
        'Bánh mì trứng thêm dưa leo',
      ],
      _ => const ['Cơm gà và canh rau', 'Phở bò thêm rau thơm', 'Bún đậu với rau sống'],
    };
    return (reason: reason, ideas: ideas);
  }

  /// Món đang xem được xét riêng, không phải một phần của lịch sử đã lưu.
  String review(Iterable<FoodItem> selected, {required bool planning}) {
    final items = selected.where((i) => i.name.trim().isNotEmpty).toList();
    if (items.isEmpty) return 'Chọn hoặc nhập tên món để xem gợi ý.';
    final drinks = items.where((i) => i.category == FoodCategory.drink);
    final drink = drinks
        .where(
          (i) =>
              !i.serving.hasReducedSugar &&
              (!i.knows(LevelAttribute.sugar) || i.levels.sugar != Level.low),
        )
        .firstOrNull;
    final sweet = items.any(
      (i) =>
          i.category != FoodCategory.drink &&
          i.knows(LevelAttribute.sugar) &&
          i.levels.sugar == Level.high,
    );
    final fatty = items.any((i) => i.knows(LevelAttribute.fat) && i.levels.fat == Level.high);
    final reduced = drinks.any((i) => i.serving.hasReducedSugar);
    final history = day.sweets > 0 && (drink != null || sweet || reduced)
        ? day.sweetHistory
        : day.mealCount == 0
        ? 'Chưa có bữa nào được ghi trước thời điểm này trong ngày.'
        : 'Bạn đã ghi ${day.mealCount} bữa trước thời điểm này trong ngày.';
    String message(String tip) => '$history $tip';
    if (drink != null) {
      if (!planning) {
        return message('Lần tới, bạn có thể chọn trà không thêm đường hoặc nước lọc.');
      }
      if (_gain && day.sweets == 0) {
        return message(
          'Nếu muốn thêm bữa phụ cho mục tiêu tăng cân, bạn có thể chọn sữa chua kèm hạt.',
        );
      }
      final small = drink.serving.size == DrinkSize.small || drink.serving.portion == Portion.half;
      if (_lighter && !small) {
        return message('Thử chọn cỡ nhỏ, bớt topping và hỏi quán xem có thể giảm đường không.');
      }
      if (day.sweets > 0) {
        return message(
          'Nếu quán cho chỉnh độ ngọt, thử gọi 30% đường hoặc đổi sang trà không thêm đường.',
        );
      }
      if (goal == Goal.lessSugar) {
        return message('Bạn có thể hỏi quán xem món này có thể bớt đường hoặc siro không.');
      }
      return message('Hỏi quán về độ ngọt của món. Bạn có thể yêu cầu bớt đường nếu thích.');
    }
    if (reduced) {
      return message(
        planning ? 'Bạn định gọi giảm đường. Hãy kiểm tra lại cách gọi thực tế trước khi lưu.' : 'Bạn đã chọn giảm đường. Mức đường của quán không cho biết chính xác lượng đường trong ly.',
      );
    }
    if (sweet) {
      return message(
        planning
            ? 'Bạn có thể chia phần món ngọt hoặc đổi sang trái cây tươi.'
            : 'Lần tới có thể thử trái cây tươi làm món tráng miệng.',
      );
    }
    if (fatty) {
      final prefix = day.highFatMeals > 0
          ? 'Đã có ${day.highFatMeals} bữa nhiều dầu mỡ trong ngày.'
          : history;
      return '$prefix ${planning ? "Nếu có thể đổi món" : "Ở bữa tiếp theo"}, thử món hấp hoặc luộc kèm rau.';
    }
    if (items.any(
      (i) =>
          i.category == FoodCategory.mainDish &&
          i.knows(LevelAttribute.veg) &&
          i.levels.veg == Level.low,
    )) {
      return message(
        planning
            ? 'Bạn có thể gọi thêm một phần rau hoặc canh rau.'
            : 'Ở bữa tới, thử thêm rau luộc hoặc canh rau.',
      );
    }
    if (drinks.isNotEmpty && drinks.length == items.length) {
      return message(
        'Món bạn chọn đang được đánh giá có độ ngọt thấp. Kiểm tra lại nếu quán có thêm siro hoặc sữa đặc.',
      );
    }
    if (items.any((i) => !i.knows(LevelAttribute.sugar))) {
      return message('Bạn có thể chọn các mức đã biết và để trống những mục chưa rõ.');
    }
    return message('Bữa tới, bạn có thể thử ${nextMeal.ideas.first.toLowerCase()}.');
  }
}
