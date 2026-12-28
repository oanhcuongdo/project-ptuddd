import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/meal_queries.dart';
import '../../application/session_service.dart';
import '../../core/di/injection_container.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/rules/daily_coach.dart';
import '../../domain/rules/daily_nutrition.dart';
import '../../domain/rules/vn_calendar.dart';
import 'shimmer_box.dart';

/// Giữ nguyên truy vấn khi sửa món. Chỉ đổi nguồn khi đổi ngày theo giờ VN.
/// [at] trống theo dõi ngày hiện tại, kể cả khi app qua đêm ở nền.
class DayNutritionBuilder extends StatefulWidget {
  const DayNutritionBuilder({super.key, this.at, this.excludeId, required this.builder});

  final DateTime? at;
  final String? excludeId;
  final Widget Function(BuildContext, DailyCoach) builder;

  @override
  State<DayNutritionBuilder> createState() => _DayNutritionBuilderState();
}

class _DayNutritionBuilderState extends State<DayNutritionBuilder> with WidgetsBindingObserver {
  final _session = sl<SessionService>();
  late DateTime _date;
  late Stream<List<Meal>> _meals;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  void _listen() {
    _midnight?.cancel();
    _date = VnCalendar.vnDateOf(widget.at ?? DateTime.now());
    _meals = sl<MealQueries>().watchDay(_date);
    if (widget.at == null) {
      final untilTomorrow = VnCalendar.dayRangeUtc(_date).end.difference(DateTime.now());
      _midnight = Timer(untilTomorrow, () => setState(_listen));
    }
  }

  @override
  void didUpdateWidget(DayNutritionBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.at == null) != (widget.at == null) ||
        _date != VnCalendar.vnDateOf(widget.at ?? DateTime.now())) {
      _listen();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.at == null) {
      setState(() {
        if (_date != VnCalendar.vnDateOf(DateTime.now())) _listen();
      });
    }
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Meal>>(
      key: ValueKey(_date),
      stream: _meals,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Chưa tải được nhật ký để gợi ý theo ngày.'),
              TextButton(onPressed: () => setState(_listen), child: const Text('Thử lại')),
            ],
          );
        }
        if (!snapshot.hasData) return const ShimmerBox(height: 92);
        final day = DailyNutrition.fromMeals(
          snapshot.data!,
          at: widget.at ?? DateTime.now(),
          excludeId: widget.excludeId,
        );
        return ListenableBuilder(
          listenable: _session,
          builder: (context, _) => widget.builder(
            context,
            DailyCoach(day, _session.goal, _session.profile?.nutrition ?? const NutritionProfile()),
          ),
        );
      },
    );
  }
}
