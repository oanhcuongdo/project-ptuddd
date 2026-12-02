import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/presentation/widgets/empty_state.dart';
import 'package:nutritrack_ai/presentation/widgets/level_chip.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('LevelChip', () {
    testWidgets('hiển thị đúng nhãn thuộc tính và mức độ (độ ngọt / rau xanh / năng lượng)', (tester) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            children: [
              LevelChip(attribute: LevelAttribute.sugar, level: Level.high),
              LevelChip(attribute: LevelAttribute.veg, level: Level.high, compact: true),
              LevelChip(attribute: LevelAttribute.energy, level: Level.low),
            ],
          ),
        ),
      );

      expect(find.text('Độ ngọt: cao'), findsOneWidget);
      expect(find.text('Rau xanh: nhiều'), findsOneWidget);
      expect(find.text('Năng lượng: nhẹ'), findsOneWidget);
    });
  });

  group('EmptyState', () {
    testWidgets('ẩn message và nút hành động khi không truyền', (tester) async {
      await tester.pumpWidget(
        wrap(
          const EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Chưa có dữ liệu',
          ),
        ),
      );

      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.text('Chưa có dữ liệu'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('hiển thị message và kích hoạt nút hành động khi chạm', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        wrap(
          EmptyState(
            icon: Icons.wifi_off,
            title: 'Mất kết nối',
            message: 'Vui lòng kiểm tra Internet',
            actionLabel: 'Thử lại',
            onAction: () => retried = true,
          ),
        ),
      );

      expect(find.text('Mất kết nối'), findsOneWidget);
      expect(find.text('Vui lòng kiểm tra Internet'), findsOneWidget);
      await tester.tap(find.text('Thử lại'));
      expect(retried, isTrue);
    });
  });
}
