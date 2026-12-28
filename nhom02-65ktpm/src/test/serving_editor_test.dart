import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/presentation/screens/review/serving_editor.dart';

void main() {
  testWidgets('Đổi cách gọi xóa mức đường cũ và giữ cỡ ly', (tester) async {
    var serving = const Serving();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 250,
            child: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => ServingEditor(
                  serving: serving,
                  isDrink: true,
                  planning: true,
                  onChanged: (v) => setState(() => serving = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> choose(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(find.text('Bạn định gọi thế nào?'), findsOneWidget);
    await choose('Cỡ ly, mức đường và khẩu phần');
    await choose('M');
    await choose('30%');
    expect(serving.hasReducedSugar, isTrue);
    await choose('Giữ nguyên');
    expect(serving.reducedSugar, isFalse);
    expect(serving.sugar, SugarChoice.unknown);
    await choose('Chưa rõ');
    expect(serving.reducedSugar, isNull);
    expect(serving.size, DrinkSize.medium);
    expect(tester.takeException(), isNull);
  });
}
