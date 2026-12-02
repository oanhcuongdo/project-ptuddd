import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/core/strings/app_strings.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/presentation/widgets/goal_option_tile.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('GoalOptionTile', () {
    testWidgets('hiển thị đúng tiêu đề, mô tả và icon khi chưa chọn', (tester) async {
      await tester.pumpWidget(
        wrap(
          GoalOptionTile(
            goal: Goal.weightLoss,
            selected: false,
            onTap: () {},
          ),
        ),
      );

      expect(find.text(AppStrings.goal(Goal.weightLoss)), findsOneWidget);
      expect(find.text(AppStrings.goalDescription(Goal.weightLoss)), findsOneWidget);
      expect(find.byIcon(Icons.monitor_weight_outlined), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });

    testWidgets('hiển thị dấu check khi được chọn và gọi callback onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          GoalOptionTile(
            goal: Goal.lessSugar,
            selected: true,
            onTap: () => tapped = true,
          ),
        ),
      );

      expect(find.text(AppStrings.goal(Goal.lessSugar)), findsOneWidget);
      expect(find.byIcon(Icons.icecream_outlined), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.tap(find.byType(ListTile));
      expect(tapped, isTrue);
    });
  });
}
