import '../enums.dart';

enum DrinkSize implements WireEnum {
  unknown('unknown'),
  small('s'),
  medium('m'),
  large('l');

  const DrinkSize(this.value);
  @override
  final String value;
}

/// Mức đường người dùng yêu cầu theo công thức của quán.
/// Không thể suy ra hàm lượng đường thực tế từ lựa chọn này.
enum SugarChoice implements WireEnum {
  unknown('unknown'),
  zero('0'),
  thirty('30'),
  fifty('50'),
  seventy('70'),
  regular('100');

  const SugarChoice(this.value);
  @override
  final String value;
}

enum Portion implements WireEnum {
  half('half'),
  one('one'),
  two('two');

  const Portion(this.value);
  @override
  final String value;
}

/// Chỉ ghi lựa chọn của người dùng. AI không tự xác nhận cách gọi món.
class Serving {
  const Serving({
    this.portion = Portion.one,
    this.size = DrinkSize.unknown,
    this.sugar = SugarChoice.unknown,
    this._reducedSugar,
  });

  final Portion portion;
  final DrinkSize size;
  final SugarChoice sugar;
  final bool? _reducedSugar;

  /// Có thể xác nhận đã xin giảm dù không biết chính xác tỷ lệ.
  bool? get reducedSugar => switch (sugar) {
    SugarChoice.unknown => _reducedSugar,
    SugarChoice.regular => false,
    _ => true,
  };

  bool get hasReducedSugar => reducedSugar == true;

  /// Công thức đường dùng để đối chiếu độ ngọt đã đánh giá. "Giữ nguyên",
  /// "100%" và "Chưa rõ" đều là công thức gốc của quán, tức là món AI đã xét.
  SugarChoice get recipe => hasReducedSugar ? sugar : SugarChoice.regular;

  Serving withReduction(bool? reduced) => Serving(
    portion: portion,
    size: size,
    sugar: reduced == reducedSugar ? sugar : SugarChoice.unknown,
    reducedSugar: reduced,
  );

  Serving copyWith({Portion? portion, DrinkSize? size, SugarChoice? sugar}) => Serving(
    portion: portion ?? this.portion,
    size: size ?? this.size,
    sugar: sugar ?? this.sugar,
    reducedSugar: sugar == null ? reducedSugar : null,
  );

  Serving get withoutDrinkDetails => Serving(portion: portion);
}
