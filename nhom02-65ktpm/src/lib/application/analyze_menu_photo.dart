import 'package:flutter/foundation.dart';

import '../core/result.dart';
import '../core/strings/menu_strings.dart';
import '../data/ai/menu_analysis_service.dart';
import '../domain/entities/tip.dart';
import '../domain/enums.dart';
import '../domain/rules/daily_nutrition.dart';
import 'ai_allowed_tips.dart';
import 'meal_queries.dart';
import 'session_service.dart';
import 'tips_cache.dart';

/// Một đề xuất gọi món đã ghép với nội dung gợi ý trong thư viện.
class MenuSuggestion {
  const MenuSuggestion({
    required this.menuItemName,
    required this.howToOrder,
    required this.reasons,
  });

  final String menuItemName;
  final String howToOrder;

  /// Lý do (bản sao gợi ý từ thư viện, không phải chữ AI tự viết).
  final List<TipSnapshot> reasons;
}

/// Giữ nguyên bối cảnh lúc quét để diễn giải đúng kết quả trên màn hình.
class MenuAnalysis {
  const MenuAnalysis({required this.goal, required this.day, required this.suggestions});

  final Goal goal;
  final DailyNutrition? day;
  final List<MenuSuggestion> suggestions;
}

/// Use case: Gọi món thông minh — gợi ý TRƯỚC khi ăn theo mục tiêu.
class AnalyzeMenuPhoto {
  AnalyzeMenuPhoto(this._ai, this._tipsCache, this._session, this._meals);

  final MenuAnalysisService _ai;
  final TipsCache _tipsCache;
  final SessionService _session;
  final MealQueries _meals;

  Future<Result<MenuAnalysis>> call(Uint8List jpeg) async {
    final dayFuture = _meals.dailyContext();
    await _tipsCache.ensureLoaded();
    final day = await dayFuture;
    final goal = _session.goal;
    final allowed = allowedTipsForAi(_tipsCache, goal);
    final result = await _ai.analyzeMenuPhoto(
      jpeg,
      goal: goal,
      allowedTips: allowed,
      day: day,
    );
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        if (!value.isMenu) {
          return const Err(AppFailure(FailureType.notRecognized, MenuStrings.notMenu));
        }
        if (value.recommendations.isEmpty) {
          return const Err(AppFailure(FailureType.notRecognized, MenuStrings.noSuggestion));
        }
        final library = {for (final tip in allowed) tip.code: tip};
        final suggestions = [
          for (final r in value.recommendations)
            MenuSuggestion(
              menuItemName: r.menuItemName,
              howToOrder: r.howToOrder,
              // Loại mã không nằm trong danh sách được phép cho lần quét này.
              reasons: r.tipCodes
                  .map((c) => library[c])
                  .whereType<Tip>()
                  .map((t) => t.toSnapshot())
                  .toList(),
            ),
        ];
        return Ok(MenuAnalysis(goal: goal, day: day, suggestions: suggestions));
    }
  }
}
