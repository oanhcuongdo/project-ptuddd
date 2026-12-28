import '../enums.dart';
import 'nutrition_levels.dart';
import 'serving.dart';
import 'tip.dart';

/// Một món trong bữa ăn.
class FoodItem {
  const FoodItem({
    required this.name,
    required this.category,
    required this.levels,
    this.serving = const Serving(),
    this.knownLevels,
    this.shortNote = '',
    this.confidence = Confidence.high,
    this.tips = const [],
  });

  final String name;
  final FoodCategory category;
  final NutritionLevels levels;
  final Serving serving;

  /// Với dữ liệu cũ, chỉ tin các mức của món có độ tin cậy cao.
  /// Với món nhập tay, chỉ tính các mức người dùng đã chọn.
  final Set<LevelAttribute>? knownLevels;

  bool knows(LevelAttribute attribute) =>
      knownLevels?.contains(attribute) ?? confidence == Confidence.high;

  /// Câu mô tả ngắn do AI viết (chỉ mô tả món, không phải lời khuyên).
  final String shortNote;
  final Confidence confidence;

  /// Bản sao các gợi ý tại thời điểm ghi.
  final List<TipSnapshot> tips;

  FoodItem copyWith({
    String? name,
    FoodCategory? category,
    NutritionLevels? levels,
    Serving? serving,
    Set<LevelAttribute>? knownLevels,
    String? shortNote,
    Confidence? confidence,
    List<TipSnapshot>? tips,
  }) {
    final nextCategory = category ?? this.category;
    final nextServing = serving ?? this.serving;
    return FoodItem(
      name: name ?? this.name,
      category: nextCategory,
      serving: nextCategory == FoodCategory.drink ? nextServing : nextServing.withoutDrinkDetails,
      levels: levels ?? this.levels,
      knownLevels: knownLevels ?? this.knownLevels,
      shortNote: shortNote ?? this.shortNote,
      confidence: confidence ?? this.confidence,
      tips: tips ?? this.tips,
    );
  }
}
