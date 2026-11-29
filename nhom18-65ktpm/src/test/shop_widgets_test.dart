import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ketnoitinhnguyenvienxemay/core/theme.dart';
import 'package:ketnoitinhnguyenvienxemay/features/shop/shop_filter.dart';
import 'package:ketnoitinhnguyenvienxemay/features/shop/widgets/shop_card_item.dart';
import 'package:ketnoitinhnguyenvienxemay/features/shop/widgets/shop_filter_bar.dart';
import 'package:ketnoitinhnguyenvienxemay/models/shop.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  group('ShopCardItem Widget Test - UC-03', () {
    const testShop = Shop(
      id: 'shop-test-1',
      ownerId: 'owner-test',
      name: 'Tiệm Sửa Xe Bách Khoa',
      category: 'repair_shop',
      phone: '0912345678',
      address: 'Số 1 Đại Cồ Việt, Hà Nội',
      latitude: 21.0070,
      longitude: 105.8430,
      openTime: '07:30:00',
      closeTime: '21:30:00',
      isOpen: true,
      rating: 4.9,
      reviewCount: 30,
      status: 'approved',
      distanceM: 450,
    );

    testWidgets('Hiển thị đầy đủ tên, địa chỉ, khoảng cách và badge mở cửa',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShopCardItem(shop: testShop),
          ),
        ),
      );

      expect(find.text('Tiệm Sửa Xe Bách Khoa'), findsOneWidget);
      expect(find.text('Số 1 Đại Cồ Việt, Hà Nội'), findsOneWidget);
      expect(find.text('450 m'), findsOneWidget);
      expect(find.text('Mở cửa'), findsOneWidget);
      expect(find.text('4.9'), findsOneWidget);
      expect(find.text('Gọi ngay'), findsOneWidget);
      expect(find.text('Chỉ đường'), findsOneWidget);
    });
  });

  group('HCI Contrast & ShopFilterBar Mobile Tests', () {
    test('ChipTheme đạt tương phản WCAG AA (>= 4.5:1) ở cả trạng thái chọn và chưa chọn', () {
      final chipTheme = buildAppTheme().chipTheme;
      final bgUnselected = chipTheme.backgroundColor!;
      final bgSelected = chipTheme.selectedColor!;
      final fgUnselected = WidgetStateProperty.resolveAs<Color?>(
        chipTheme.labelStyle?.color,
        const <WidgetState>{},
      )!;
      final fgSelected = WidgetStateProperty.resolveAs<Color?>(
        chipTheme.labelStyle?.color,
        const <WidgetState>{WidgetState.selected},
      )!;

      expect(_contrastRatio(fgUnselected, bgUnselected), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(fgSelected, bgSelected), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(Colors.white, AppColors.motoOrangeDark),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, AppColors.successDark),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('ShopFilterBar hiển thị đủ bộ lọc, đếm kết quả và nút Đặt lại trên mobile 360dp', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var resetTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: ShopFilterBar(
                searchQuery: '',
                selectedCategory: 'repair_shop',
                selectedRadiusMeters: 5000,
                isOpenOnly: true,
                selectedSort: ShopSort.highestRated,
                resultCount: 4,
                onSearchChanged: (_) {},
                onCategoryChanged: (_) {},
                onRadiusChanged: (_) {},
                onOpenOnlyChanged: (_) {},
                onSortChanged: (_) {},
                onResetFilters: () => resetTapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('Tiệm sửa xe'), findsOneWidget);
      expect(find.text('Đang mở'), findsOneWidget);
      expect(find.text('4 địa điểm'), findsOneWidget);
      expect(find.text('Đặt lại'), findsOneWidget);

      await tester.ensureVisible(find.text('Đặt lại'));
      await tester.tap(find.text('Đặt lại'));
      expect(resetTapped, isTrue);
    });
  });
}
