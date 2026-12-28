import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutritrack_ai/domain/entities/food_item.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/presentation/widgets/level_chip.dart';
import 'package:nutritrack_ai/presentation/widgets/meal_card.dart';

import 'helpers/fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('vi_VN'));

  Future<Level?> sugarChip(WidgetTester tester, List<FoodItem> items) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MealCard(meal: meal(vn(2026, 11, 30), items))),
      ),
    );
    return tester
        .widgetList<LevelChip>(find.byType(LevelChip))
        .where((chip) => chip.attribute == LevelAttribute.sugar)
        .firstOrNull
        ?.level;
  }

  testWidgets('Còn ly chưa rõ độ ngọt thì không ghi cả bữa có độ ngọt thấp', (tester) async {
    final tea = sugaryDrink().copyWith(
      serving: const Serving(sugar: SugarChoice.thirty),
      knownLevels: {},
    );
    expect(await sugarChip(tester, [food(), tea]), isNull);
    expect(await sugarChip(tester, [food()]), Level.low);
    // Đã có một ly chắc chắn ngọt cao thì vẫn hiện.
    expect(await sugarChip(tester, [sugaryDrink(), tea]), Level.high);
  });
}
