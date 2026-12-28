import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/presentation/widgets/nutrition_profile_tile.dart';

void main() {
  testWidgets('Sửa hồ sơ, nhập số thập phân và xóa các mục không dùng', (tester) async {
    NutritionProfile? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NutritionProfileTile(
            value: const NutritionProfile(
              weightKg: 65.2,
              targetWeightKg: 70,
              activity: ActivityLevel.low,
            ),
            onChanged: (value) => saved = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Số đo và vận động'));
    await tester.pumpAndSettle();
    expect(find.text('65,2'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '1700');
    await tester.enterText(fields.at(1), '66,5');
    await tester.enterText(fields.last, '');
    await tester.tap(find.text('Ít vận động'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.textContaining('300 cm'), findsOneWidget);
    await tester.enterText(fields.first, '170.5');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(saved?.heightCm, 170.5);
    expect(saved?.weightKg, 66.5);
    expect(saved?.targetWeightKg, isNull);
    expect(saved?.activity, isNull);
  });
}
