import 'package:flutter/material.dart';

import '../../../application/confirm_and_save_meal.dart';
import '../../../application/tip_resolver.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/result.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/strings/diary_strings.dart';
import '../../../domain/entities/food_item.dart';
import '../../../domain/entities/meal.dart';
import '../../../domain/entities/nutrition_levels.dart';
import '../../../domain/entities/serving.dart';
import '../../../domain/enums.dart';
import '../../../domain/rules/meal_type_rules.dart';
import '../../../domain/rules/vn_calendar.dart';
import '../../utils/formatters.dart';
import '../../widgets/day_nutrition_builder.dart';
import '../../widgets/disclaimer_note.dart';
import '../scan/scan_options_sheet.dart';
import 'food_item_card.dart';
import 'review_controller.dart';

/// Màn hình Xác nhận / Sửa bữa ăn.
///
/// Dùng chung cho: nhập thủ công, kết quả quét AI, nhập tên món, gọi món,
/// ăn lại (giữ để sửa) và sửa bữa đã lưu. Chỉ ghi Firestore khi nhấn "Lưu".
class ReviewMealScreen extends StatefulWidget {
  const ReviewMealScreen({
    super.key,
    required this.items,
    required this.inputMethod,
    this.fromAi = false,
    this.planning = false,
    this.existingMeal,
    this.initialEatenAt,
    this.initialMealType,
  });

  final List<FoodItem> items;
  final InputMethod inputMethod;
  final bool fromAi;
  final bool planning;
  final Meal? existingMeal;
  final DateTime? initialEatenAt;
  final MealType? initialMealType;

  /// Mở màn hình; trả về true nếu đã lưu.
  static Future<bool> open(
    BuildContext context, {
    required List<FoodItem> items,
    required InputMethod inputMethod,
    bool fromAi = false,
    bool planning = false,
    Meal? existingMeal,
    DateTime? initialEatenAt,
    MealType? initialMealType,
    bool replace = false,
  }) async {
    final route = MaterialPageRoute<bool>(
      builder: (_) => ReviewMealScreen(
        items: items,
        inputMethod: inputMethod,
        fromAi: fromAi,
        planning: planning,
        existingMeal: existingMeal,
        initialEatenAt: initialEatenAt,
        initialMealType: initialMealType,
      ),
    );
    final navigator = Navigator.of(context);
    final saved = replace ? await navigator.pushReplacement(route) : await navigator.push(route);
    return saved ?? false;
  }

  /// Nhập thủ công: một món trống, chọn mức độ bằng chip.
  /// [vnDate]: ngày trong nhật ký (null = hôm nay).
  static Future<bool> openManual(
    BuildContext context, {
    DateTime? vnDate,
    MealType? mealType,
    String name = '',
    bool planning = false,
    InputMethod inputMethod = InputMethod.manual,
    bool replace = false,
  }) {
    DateTime? eatenAt;
    final today = VnCalendar.vnDateOf(DateTime.now());
    if (vnDate != null && vnDate != today) {
      final t = MealTypeRules.typicalTime(mealType ?? MealType.lunch);
      eatenAt = VnCalendar.combineVn(vnDate, t.hour, t.minute);
    }
    return open(
      context,
      items: [FoodItem(name: name, category: FoodCategory.mainDish,
          levels: const NutritionLevels(), knownLevels: const {})],
      planning: planning,
      inputMethod: inputMethod,
      initialEatenAt: eatenAt,
      initialMealType: mealType,
      replace: replace,
    );
  }

  /// Sửa một bữa đã lưu.
  static Future<bool> openExisting(BuildContext context, Meal meal) => open(
        context,
        items: meal.items,
        inputMethod: meal.inputMethod,
        fromAi: meal.inputMethod == InputMethod.photo || meal.inputMethod == InputMethod.menu,
        existingMeal: meal,
      );

  @override
  State<ReviewMealScreen> createState() => _ReviewMealScreenState();
}

class _ReviewMealScreenState extends State<ReviewMealScreen> {
  late final ReviewController _controller;
  late bool _planning = widget.planning && widget.existingMeal == null;

  void _changeMode(bool planning) {
    if (_planning == planning) return;
    FocusScope.of(context).unfocus();
    setState(() => _planning = planning);
    if (!planning) {
      final now = DateTime.now().toUtc();
      _controller.setEatenAt(now);
      _controller.setMealType(MealTypeRules.defaultFor(now));
    }
  }

  void _chooseAnother() {
    final nav = Navigator.of(context);
    nav.pop(false);
    // Quay lại ngay danh sách gợi ý nếu món được chọn từ thực đơn.
    if (widget.inputMethod != InputMethod.menu && nav.overlay != null) {
      ScanOptionsSheet.show(nav.overlay!.context);
    }
  }

  @override
  void initState() {
    super.initState();
    final tips = sl<TipResolver>();
    _controller = ReviewController(
      items: widget.items,
      inputMethod: widget.inputMethod,
      fromAi: widget.fromAi,
      tips: tips,
      save: sl<ConfirmAndSaveMeal>(),
      existingMeal: widget.existingMeal,
      initialEatenAt: widget.initialEatenAt,
      initialMealType: widget.initialMealType,
    );
    // Món thủ công: gắn gợi ý theo quy tắc khi thư viện tips sẵn sàng.
    if (!widget.fromAi && widget.existingMeal == null) {
      tips.ensureLoaded().then((_) {
        if (mounted) _controller.refreshManualTips();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final vnNow = VnCalendar.toVnWallClock(DateTime.now());
    final current = VnCalendar.toVnWallClock(_controller.eatenAt);
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(vnNow.year - 1),
      lastDate: DateTime(vnNow.year, vnNow.month, vnNow.day),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null) return;
    _controller.setEatenAt(VnCalendar.combineVn(
      DateTime.utc(date.year, date.month, date.day),
      time.hour,
      time.minute,
    ));
  }

  void _save() {
    if (_planning) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    switch (_controller.save()) {
      case Ok():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(ReviewStrings.saved)));
        Navigator.of(context).pop(true);
      case Err(:final failure):
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_planning ? ReviewStrings.discardPreviewTitle : ReviewStrings.discardTitle),
        content: Text(
            _planning ? ReviewStrings.discardPreviewMessage : ReviewStrings.discardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(ReviewStrings.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(ReviewStrings.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return PopScope(
          // Xem món từ thực đơn: danh sách gợi ý vẫn còn ở màn trước nên không cần hỏi.
          canPop: !_controller.dirty || (_planning && widget.inputMethod == InputMethod.menu),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmDiscard();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(_planning ? 'Xem trước món' : _controller.isEditingExisting
                  ? ReviewStrings.titleEdit
                  : ReviewStrings.titleNew),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (!_controller.isEditingExisting && widget.initialEatenAt == null) ...[
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: true, label: Text('Đang chọn món')),
                      ButtonSegment(value: false, label: Text('Đã ăn / uống')),
                    ],
                    selected: {_planning},
                    onSelectionChanged: (v) => _changeMode(v.single),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildAdvice(context),
                if (!_planning) ...[
                  const SizedBox(height: 8),
                  _buildMealInfo(context),
                ],
                const SizedBox(height: 12),
                for (final entry in _controller.entries)
                  FoodItemCard(key: entry.key, entry: entry, controller: _controller, planning: _planning),
                OutlinedButton.icon(
                  onPressed: _controller.entries.length >= 10 ? null : _controller.addBlankItem,
                  icon: const Icon(Icons.add),
                  label: const Text(ReviewStrings.addItem),
                ),
                const SizedBox(height: 16),
                const DisclaimerNote(full: true),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: _planning ? () => _changeMode(false) : _save,
                  child: Text(_planning ? 'Đã ăn, chuyển sang ghi bữa'
                      : _controller.isEditingExisting ? AppStrings.save : 'Lưu vào nhật ký',
                      textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdvice(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DayNutritionBuilder(
      at: _planning ? null : _controller.eatenAt,
      excludeId: widget.existingMeal?.id,
      builder: (_, coach) {
        final selected = _controller.entries.where((e) => e.selected);
        final items = selected.map((e) => e.item);
        // Chỉ áp dụng nút nhanh khi có đúng một ly, tránh sửa nhầm món.
        final drink = selected.where((e) => e.item.category == FoodCategory.drink).singleOrNull;
        final quickChoice = drink != null && drink.item.name.trim().isNotEmpty &&
            drink.item.serving.reducedSugar == null &&
            drink.item.knows(LevelAttribute.sugar) && drink.item.levels.sugar != Level.low &&
            (coach.day.sweets > 0 || coach.goal == Goal.lessSugar);
        return Container(
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.tips_and_updates_outlined, size: 20, color: scheme.onPrimaryContainer),
                const SizedBox(width: 8),
                Expanded(child: Text(AppStrings.goal(coach.goal),
                    style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onPrimaryContainer, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 6),
              Text(coach.review(items, planning: _planning),
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer)),
              if (_planning) ...[
                const SizedBox(height: 8),
                Text('Chưa ghi vào nhật ký', style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer)),
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
                  if (quickChoice)
                    FilledButton.tonal(
                      onPressed: () => _controller.setServing(
                        drink, drink.item.serving.copyWith(sugar: SugarChoice.thirty)),
                      child: const Text('Chọn mức 30%'),
                    ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: scheme.onPrimaryContainer),
                    onPressed: _chooseAnother,
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Đổi món'),
                  ),
                ]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMealInfo(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ReviewStrings.mealType, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                for (final type in MealType.values)
                  ChoiceChip(
                    label: Text(AppStrings.mealType(type)),
                    selected: _controller.mealType == type,
                    onSelected: (_) => _controller.setMealType(type),
                  ),
              ],
            ),
            const Divider(height: 24),
            InkWell(
              onTap: _pickDateTime,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, size: 20),
                    const SizedBox(width: 8),
                    Text('${ReviewStrings.time}: ', style: theme.textTheme.labelLarge),
                    Expanded(child: Text(Formatters.dateTime(_controller.eatenAt))),
                    const Icon(Icons.edit_calendar_outlined, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
