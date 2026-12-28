import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutritrack_ai/application/confirm_and_save_meal.dart';
import 'package:nutritrack_ai/application/meal_events.dart';
import 'package:nutritrack_ai/application/meal_queries.dart';
import 'package:nutritrack_ai/application/session_service.dart';
import 'package:nutritrack_ai/application/tip_resolver.dart';
import 'package:nutritrack_ai/core/di/injection_container.dart';
import 'package:nutritrack_ai/core/strings/diary_strings.dart';
import 'package:nutritrack_ai/domain/entities/food_item.dart';
import 'package:nutritrack_ai/domain/entities/meal.dart';
import 'package:nutritrack_ai/domain/entities/serving.dart';
import 'package:nutritrack_ai/domain/entities/tip.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/repositories/auth_repository.dart';
import 'package:nutritrack_ai/domain/repositories/favorite_repository.dart';
import 'package:nutritrack_ai/domain/repositories/meal_repository.dart';
import 'package:nutritrack_ai/presentation/screens/review/review_meal_screen.dart';

import 'helpers/fixtures.dart';

class _Session extends Fake with ChangeNotifier implements SessionService {
  @override
  final UserProfile profile = const UserProfile(
    uid: 'user',
    displayName: 'An',
    goal: Goal.lessSugar,
    ageConfirmed: true,
  );

  @override
  Goal get goal => profile.goal;

  @override
  String get uid => profile.uid;

  @override
  AuthUser get user => AuthUser(uid: uid);
}

class _Diary extends Fake implements MealRepository {
  final saved = <Meal>[];

  @override
  Stream<List<Meal>> watchMealsBetween(String uid, DateTime startUtc, DateTime endUtc) {
    return Stream.value([
      meal(startUtc, [sugaryDrink().copyWith(name: 'Cà phê sữa')]).copyWith(id: 'coffee'),
      meal(startUtc, [sugaryDrink().copyWith(name: 'Nước ngọt')]).copyWith(id: 'soda'),
    ]);
  }

  @override
  String addMeal(String uid, Meal meal) {
    saved.add(meal);
    return 'new';
  }
}

class _Favorites extends Fake implements FavoriteRepository {
  @override
  void recordUse(String uid, FoodItem item) {}
}

class _Tips extends Fake implements TipResolver {
  @override
  List<TipSnapshot> afterEdit(FoodItem item) => const [];
}

void main() {
  late _Diary diary;
  setUpAll(() => initializeDateFormatting('vi_VN'));
  setUp(() {
    final session = _Session();
    final favorites = _Favorites();
    diary = _Diary();
    sl.registerSingleton<SessionService>(session);
    sl.registerSingleton<TipResolver>(_Tips());
    sl.registerSingleton<MealQueries>(MealQueries(diary, favorites, session));
    sl.registerSingleton<ConfirmAndSaveMeal>(
      ConfirmAndSaveMeal(diary, favorites, session, MealEvents()),
    );
  });
  tearDown(() => sl.reset());

  testWidgets('Xem trước trà sữa dùng hai đồ uống đã ghi, chỉ thêm bữa khi bấm lưu', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 660));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ReviewMealScreen.open(
                context,
                items: [sugaryDrink()],
                inputMethod: InputMethod.photo,
                fromAi: true,
                planning: true,
              ),
              child: const Text('Xem trước'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Xem trước'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 đồ uống'), findsOneWidget);
    expect(find.textContaining('30% đường'), findsOneWidget);
    expect(find.text('Lưu vào nhật ký'), findsNothing);
    expect(diary.saved, isEmpty);
    await tester.tap(find.text('Chọn mức 30%'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bạn định gọi giảm đường'), findsOneWidget);
    expect(diary.saved, isEmpty);

    await tester.tap(find.text('Đã ăn, chuyển sang ghi bữa'));
    await tester.pumpAndSettle();
    expect(diary.saved, isEmpty);
    await tester.tap(find.text('Lưu vào nhật ký'));
    await tester.pumpAndSettle();
    expect(diary.saved.single.items.single.name, 'Trà sữa');
    expect(diary.saved.single.items.single.serving.sugar, SugarChoice.thirty);
    expect(diary.saved.single.items.single.knows(LevelAttribute.sugar), isFalse);
    expect(diary.saved.single.inputMethod, InputMethod.photo);
  });

  Future<void> openPreview(WidgetTester tester, InputMethod method) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => ReviewMealScreen.open(
              context,
              items: [sugaryDrink()],
              inputMethod: method,
              fromAi: true,
              planning: true,
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  testWidgets('Quay lại khi vừa quét món thì hỏi trước, chọn Ở lại vẫn còn kết quả', (
    tester,
  ) async {
    await openPreview(tester, InputMethod.photo);
    expect(find.text(ReviewStrings.discardPreviewTitle), findsOneWidget);
    await tester.tap(find.text(ReviewStrings.keepEditing));
    await tester.pumpAndSettle();
    expect(find.text('Trà sữa'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReviewStrings.discard));
    await tester.pumpAndSettle();
    expect(find.text('Mở'), findsOneWidget);
    expect(diary.saved, isEmpty);
  });

  testWidgets('Xem món từ thực đơn thì quay lại danh sách gợi ý ngay', (tester) async {
    await openPreview(tester, InputMethod.menu);
    expect(find.text(ReviewStrings.discardPreviewTitle), findsNothing);
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('Sửa ly nước ngọt không tính lại chính ly đó vào lịch sử', (tester) async {
    final existing = meal(vn(2026, 1, 10), [
      sugaryDrink().copyWith(name: 'Nước ngọt'),
    ]).copyWith(id: 'soda', inputMethod: InputMethod.photo);
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewMealScreen(
          items: existing.items,
          inputMethod: existing.inputMethod,
          existingMeal: existing,
          fromAi: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('1 đồ uống'), findsOneWidget);
    expect(find.textContaining('2 đồ uống'), findsNothing);
    expect(diary.saved, isEmpty);
  });
}
