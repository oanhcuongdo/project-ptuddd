import '../../domain/entities/serving.dart';

extension PortionLabel on Portion {
  String get label => switch (this) {
    Portion.half => 'Nửa phần',
    Portion.one => '1 phần',
    Portion.two => '2 phần',
  };
}

extension ServingLabel on Serving {
  String get summary => [
    if (portion != Portion.one) portion.label,
    if (size != DrinkSize.unknown) 'Cỡ ${size.value.toUpperCase()}',
    if (sugar != SugarChoice.unknown)
      '${sugar.value}% đường'
    else if (reducedSugar != null)
      hasReducedSugar ? 'Giảm đường' : 'Giữ nguyên đường',
  ].join(' · ');

  /// Tên món kèm cách gọi, ví dụ "Trà sữa (30% đường)".
  String describe(String name) => summary.isEmpty ? name : '$name ($summary)';
}
