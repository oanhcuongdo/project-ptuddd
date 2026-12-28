import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart' show Part, Schema, TextPart;
import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/application/analyze_menu_photo.dart';
import 'package:nutritrack_ai/application/meal_queries.dart';
import 'package:nutritrack_ai/application/session_service.dart';
import 'package:nutritrack_ai/application/tips_cache.dart';
import 'package:nutritrack_ai/core/result.dart';
import 'package:nutritrack_ai/data/ai/gemini_client.dart';
import 'package:nutritrack_ai/data/ai/menu_analysis_service.dart';
import 'package:nutritrack_ai/data/ai/prompt_builder.dart';
import 'package:nutritrack_ai/domain/entities/meal.dart';
import 'package:nutritrack_ai/domain/entities/tip.dart';
import 'package:nutritrack_ai/domain/enums.dart';
import 'package:nutritrack_ai/domain/repositories/auth_repository.dart';
import 'package:nutritrack_ai/domain/repositories/favorite_repository.dart';
import 'package:nutritrack_ai/domain/repositories/meal_repository.dart';
import 'package:nutritrack_ai/domain/rules/daily_nutrition.dart';

import '../helpers/fixtures.dart';

class _Session extends Fake implements SessionService {
  @override
  AuthUser? user = const AuthUser(uid: 'private-uid');

  @override
  String get uid => user!.uid;

  @override
  Goal get goal => Goal.lessSugar;
}

class _Favorites extends Fake implements FavoriteRepository {}

class _Meals extends Fake implements MealRepository {
  _Meals(this.watch);
  final Stream<List<Meal>> Function(DateTime startUtc) watch;
  late DateTime start, end;

  @override
  Stream<List<Meal>> watchMealsBetween(String uid, DateTime startUtc, DateTime endUtc) {
    start = startUtc;
    end = endUtc;
    return watch(startUtc);
  }
}

class _Tips extends Fake implements TipsCache {
  @override
  Future<void> ensureLoaded() async {}

  @override
  List<Tip> get tips => [
    tip('less_sugar', goals: const [Goal.lessSugar]),
    tip('other_goal', goals: const [Goal.weightLoss]),
  ];
}

class _Gemini extends Fake implements GeminiClient {
  late String prompt;

  @override
  Future<Result<String>> generateJson({
    required String systemInstruction,
    required Schema schema,
    required List<Part> parts,
  }) async {
    prompt = systemInstruction + parts.whereType<TextPart>().map((p) => p.text).join();
    return const Ok('''{"is_menu":true,"recommendations":[
      {"menu_item_name":"Trà xanh","how_to_order":"Bớt đường nếu được",
       "reason_tip_codes":["less_sugar","other_goal"]}
    ]}''');
  }
}

void main() {
  final at = vn(2026, 11, 23, 0, 30);
  final session = _Session();

  test('Dùng đúng ngày VN và chỉ lấy các món đã ghi tới thời điểm quét', () async {
    final repo = _Meals(
      (_) => Stream.value([
        meal(vn(2026, 11, 23, 0, 5), [sugaryDrink()]),
        meal(vn(2026, 11, 23, 1), [sugaryDrink()]),
      ]),
    );
    final day = await MealQueries(repo, _Favorites(), session).dailyContext(now: at);
    expect(repo.start, DateTime.utc(2026, 11, 22, 17));
    expect(repo.end, DateTime.utc(2026, 11, 23, 17));
    expect(day?.sugaryDrinks, 1);
  });

  test('Quét menu chỉ gửi số đếm và gợi ý, bỏ mã ngoài mục tiêu được phép', () async {
    final ai = _Gemini();
    final repo = _Meals(
      (start) => Stream.value([
        meal(start, [sugaryDrink().copyWith(name: 'Món riêng tư')]),
      ]),
    );
    final scan = AnalyzeMenuPhoto(
      MenuAnalysisService(ai),
      _Tips(),
      session,
      MealQueries(repo, _Favorites(), session),
    );
    final result = (await scan(Uint8List(1))).valueOrNull!;
    final day = result.day!;
    expect(day.sweetNames, ['Món riêng tư']);
    expect(ai.prompt, contains(day.summary));
    expect(ai.prompt, contains(day.menuHint));
    expect(ai.prompt, isNot(contains('Món riêng tư')));
    expect(ai.prompt, isNot(contains(session.uid)));
    expect(result.suggestions.single.reasons.single.code, 'less_sugar');
  });

  test('Nhật ký trống hoặc lỗi vẫn quét được mà không suy diễn lịch sử', () async {
    final empty = DailyNutrition.fromMeals([], at: at);
    expect(PromptBuilder.dailyContext(empty), isEmpty);
    final ai = _Gemini();
    final repo = _Meals((_) => Stream.error(Exception('Không đọc được nhật ký')));
    final scan = AnalyzeMenuPhoto(
      MenuAnalysisService(ai),
      _Tips(),
      session,
      MealQueries(repo, _Favorites(), session),
    );
    final result = (await scan(Uint8List(1))).valueOrNull!;
    expect(result.day, isNull);
    expect(ai.prompt, isNot(contains(empty.summary)));
    expect(result.suggestions.single.menuItemName, 'Trà xanh');
  });

  test('Nhật ký phản hồi chậm thì hủy lắng nghe và bỏ qua bối cảnh', () async {
    final controller = StreamController<List<Meal>>();
    final queries = MealQueries(_Meals((_) => controller.stream), _Favorites(), session);
    final pending = queries.dailyContext(now: at);
    expect(controller.hasListener, isTrue);
    expect(await pending.timeout(const Duration(seconds: 5)), isNull);
    expect(controller.hasListener, isFalse);
    await controller.close();
  });
}
