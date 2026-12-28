import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/health_profile.dart';
import '../domain/profile_time.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.initialProfile,
    required this.save,
    required this.openManualSchedule,
  });

  final HealthProfile initialProfile;
  final Future<void> Function(HealthProfile) save;
  final VoidCallback openManualSchedule;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late HealthProfile _lastSaved = widget.initialProfile;
  late bool _adult = _lastSaved.adultConfirmed;
  late bool _needsGuidance = _lastSaved.requiresProfessionalGuidance;
  late ProfileGoal? _goal = _lastSaved.goal;
  late ActivityLevel? _activity = _lastSaved.activityLevel;
  late String? _occupation = _lastSaved.occupation;
  late AllergyStatus _allergyStatus = _lastSaved.allergyStatus;
  late int? _sleepStart = _lastSaved.sleepStart;
  late int? _sleepEnd = _lastSaved.sleepEnd;
  late final _zone = TextEditingController(text: _lastSaved.timeZone);
  late final _minutes = _numberController(_lastSaved.sessionMinutes);
  late final _sessions = _numberController(_lastSaved.sessionsPerWeek);
  late final _exerciseBudget = _numberController(_lastSaved.exerciseBudget);
  late final _mealBudget = _numberController(_lastSaved.mealBudget);
  late final _avoided = TextEditingController(
    text: _lastSaved.avoidedIngredients.join(', '),
  );
  late final _equipment = _lastSaved.equipment.toSet();
  late final _sports = _lastSaved.preferredSports.toSet();
  late final _avoidSports = _lastSaved.dislikedSports.toSet();
  late final _limits = _lastSaved.movementLimits.toSet();
  late final _allergens = _lastSaved.allergens.toSet();
  bool _saving = false;
  String? _feedback;

  static TextEditingController _numberController(int? value) =>
      TextEditingController(text: value?.toString());

  @override
  void dispose() {
    for (final field in [
      _zone,
      _minutes,
      _sessions,
      _exerciseBudget,
      _mealBudget,
      _avoided,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final zone = _zone.text.trim();
    final ingredients = _avoided.text
        .split(RegExp(r'[,;\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (ingredients.any((item) => HealthProfile.ingredientCode(item).isEmpty)) {
      setState(() => _feedback = 'Hãy nhập tên nguyên liệu hợp lệ.');
      return;
    }
    final profile = HealthProfile(
      adultConfirmed: _adult,
      requiresProfessionalGuidance: _needsGuidance,
      timeZone: zone.isEmpty ? null : zone,
      goal: _goal,
      activityLevel: _activity,
      occupation: _occupation,
      sessionMinutes: int.tryParse(_minutes.text.trim()),
      sessionsPerWeek: int.tryParse(_sessions.text.trim()),
      exerciseBudget: int.tryParse(_exerciseBudget.text.trim()),
      mealBudget: int.tryParse(_mealBudget.text.trim()),
      sleepStart: _sleepStart,
      sleepEnd: _sleepEnd,
      allergyStatus: _allergyStatus,
      allergens: _allergyStatus == AllergyStatus.declared
          ? _allergens
          : const [],
      avoidedIngredients: ingredients,
      equipment: _equipment,
      preferredSports: _sports,
      dislikedSports: _avoidSports,
      movementLimits: _limits,
    );
    setState(() {
      _saving = true;
      _feedback = null;
    });
    try {
      profile.validate();
      await widget.save(profile);
      if (!mounted) return;
      setState(() {
        _lastSaved = profile;
        _feedback = 'Đã lưu hồ sơ.';
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _feedback = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _feedback =
              'Không thể lưu hồ sơ. Tải lại trang nếu hồ sơ đã đổi trên thiết bị khác.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickSleepTime({required bool start}) async {
    final value = (start ? _sleepStart : _sleepEnd) ?? (start ? 1320 : 360);
    final time = await showTimePicker(
      context: context,
      useRootNavigator: false,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (time == null || !mounted) return;
    setState(() {
      if (start) {
        _sleepStart = time.hour * 60 + time.minute;
      } else {
        _sleepEnd = time.hour * 60 + time.minute;
      }
    });
  }

  Widget _choice<T>(
    String label,
    T? value,
    Map<T, String> choices,
    ValueChanged<T?> changed, {
    IconData? icon,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, size: 19) : null,
      ),
      items: [
        DropdownMenuItem<T>(child: const Text('Chưa khai báo')),
        for (final item in choices.entries)
          DropdownMenuItem(value: item.key, child: Text(item.value)),
      ],
      onChanged: _saving ? null : (next) => setState(() => changed(next)),
    );
  }

  Widget _number(
    String label,
    TextEditingController controller,
    int minimum, {
    int? maximum,
    IconData? icon,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, size: 19) : null,
      ),
      keyboardType: TextInputType.number,
      validator: (text) {
        final value = text?.trim() ?? '';
        if (value.isEmpty) return null;
        final number = int.tryParse(value);
        if (number == null ||
            number < minimum ||
            (maximum != null && number > maximum)) {
          return maximum == null
              ? 'Nhập số nguyên từ $minimum.'
              : 'Nhập số nguyên từ $minimum đến $maximum.';
        }
        return null;
      },
    );
  }

  Widget _choices(
    String label,
    Map<String, String> options,
    Set<String> selected, {
    Set<String>? opposite,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final option in options.entries)
              FilterChip(
                label: Text(option.value),
                selected: selected.contains(option.key),
                onSelected: _saving
                    ? null
                    : (enabled) => setState(() {
                        if (enabled) {
                          selected.add(option.key);
                          opposite?.remove(option.key);
                        } else {
                          selected.remove(option.key);
                        }
                      }),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _pair(bool isWide, Widget left, Widget right) {
    if (!isWide) {
      return Column(
        children: [
          left,
          const SizedBox(height: 12),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final blockedReason = _lastSaved.automaticScheduleBlockReason;
    return Form(
      key: _form,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= AppBreakpoints.medium;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: SmoothEntrance(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Trạng thái & Điều kiện an toàn
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionHeader(
                          icon: Icons.verified_user_outlined,
                          title: 'Trạng thái & Điều kiện an toàn',
                          color: AppColors.featureProfile,
                          background: AppColors.featureProfileSoft,
                        ),
                        const SizedBox(height: 12),
                        AppNoticeBanner(
                          message:
                              blockedReason ??
                              'Hồ sơ đã đủ dữ liệu cơ bản cho gợi ý vận động.',
                          tone: blockedReason == null
                              ? AppBannerTone.success
                              : AppBannerTone.warning,
                        ),
                        if (!_lastSaved.allergiesAreConfirmed) ...[
                          const SizedBox(height: 8),
                          const AppNoticeBanner(
                            message:
                                'Xác nhận dị ứng để sử dụng gợi ý món ăn.',
                            tone: AppBannerTone.info,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: widget.openManualSchedule,
                            icon: const Icon(
                              Icons.edit_calendar_outlined,
                              size: 17,
                            ),
                            label: const Text('Mở lịch thủ công'),
                          ),
                        ),
                        const Divider(height: 12),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _adult,
                          onChanged: _saving
                              ? null
                              : (value) =>
                                    setState(() => _adult = value ?? false),
                          title: const Text(
                            'Tôi xác nhận mình từ 18 tuổi trở lên',
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _needsGuidance,
                          onChanged: _saving
                              ? null
                              : (value) => setState(
                                  () => _needsGuidance = value ?? false,
                                ),
                          title: const Text(
                            'Tôi cần hướng dẫn chuyên môn trước khi lập lịch tự động',
                          ),
                          subtitle: const Text(
                            'Khi bật, bạn dùng lịch thủ công và ứng dụng tạm dừng gợi ý môn tập, món ăn.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Thông tin chung & Mục tiêu
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionHeader(
                          icon: Icons.flag_outlined,
                          title: 'Thông tin chung & Mục tiêu',
                          color: AppColors.primary,
                          background: AppColors.primarySoft,
                        ),
                        const SizedBox(height: 14),
                        _pair(
                          isWide,
                          TextFormField(
                            controller: _zone,
                            enabled: !_saving,
                            decoration: const InputDecoration(
                              labelText: 'Múi giờ',
                              hintText: defaultProfileZone,
                              helperText: 'Ví dụ Asia/Ho_Chi_Minh hoặc UTC',
                              prefixIcon: Icon(Icons.public_rounded, size: 19),
                            ),
                            autocorrect: false,
                            validator: (value) {
                              final zone = value?.trim() ?? '';
                              return zone.isEmpty ||
                                      profileLocation(zone) != null
                                  ? null
                                  : 'Múi giờ không hợp lệ.';
                            },
                          ),
                          _choice(
                            'Mục tiêu',
                            _goal,
                            HealthProfile.goals,
                            (value) => _goal = value,
                            icon: Icons.track_changes_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _pair(
                          isWide,
                          _choice(
                            'Mức vận động hiện tại',
                            _activity,
                            HealthProfile.activityLevels,
                            (value) => _activity = value,
                            icon: Icons.directions_run_rounded,
                          ),
                          _choice(
                            'Công việc',
                            _occupation,
                            {
                              ...HealthProfile.occupations,
                              if (_occupation != null &&
                                  !HealthProfile.occupations.containsKey(
                                    _occupation,
                                  ))
                                _occupation!: _occupation!,
                            },
                            (value) => _occupation = value,
                            icon: Icons.work_outline_rounded,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Kế hoạch vận động & Ngân sách
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionHeader(
                          icon: Icons.fitness_center_rounded,
                          title: 'Vận động & Ngân sách',
                          color: AppColors.featureActivity,
                          background: AppColors.featureActivitySoft,
                        ),
                        const SizedBox(height: 14),
                        _pair(
                          isWide,
                          _number(
                            'Số buổi có thể tập mỗi tuần',
                            _sessions,
                            1,
                            maximum: 14,
                            icon: Icons.repeat_rounded,
                          ),
                          _number(
                            'Số phút có thể tập mỗi buổi',
                            _minutes,
                            1,
                            maximum: 240,
                            icon: Icons.timer_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _pair(
                          isWide,
                          _number(
                            'Ngân sách mỗi buổi tập (đồng)',
                            _exerciseBudget,
                            0,
                            icon: Icons.payments_outlined,
                          ),
                          _number(
                            'Ngân sách mỗi bữa ăn (đồng)',
                            _mealBudget,
                            0,
                            icon: Icons.restaurant_outlined,
                          ),
                        ),
                        _choices(
                          'Môn tập yêu thích',
                          HealthProfile.sports,
                          _sports,
                          opposite: _avoidSports,
                        ),
                        _choices(
                          'Môn tập muốn tránh',
                          HealthProfile.sports,
                          _avoidSports,
                          opposite: _sports,
                        ),
                        _choices(
                          'Thiết bị sẵn có',
                          HealthProfile.availableEquipment,
                          _equipment,
                        ),
                        _choices(
                          'Giới hạn vận động',
                          HealthProfile.movementOptions,
                          _limits,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Dị ứng & Thực phẩm cần tránh
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionHeader(
                          icon: Icons.restaurant_menu_rounded,
                          title: 'Dị ứng & Thực phẩm',
                          color: AppColors.featureNutrition,
                          background: AppColors.featureNutritionSoft,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<AllergyStatus>(
                          initialValue: _allergyStatus,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Tình trạng dị ứng thực phẩm',
                            prefixIcon: Icon(
                              Icons.health_and_safety_outlined,
                              size: 19,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: AllergyStatus.unconfirmed,
                              child: Text('Chưa xác nhận'),
                            ),
                            DropdownMenuItem(
                              value: AllergyStatus.none,
                              child: Text('Đã xác nhận không có dị ứng'),
                            ),
                            DropdownMenuItem(
                              value: AllergyStatus.declared,
                              child: Text('Có dị ứng cần khai báo'),
                            ),
                          ],
                          onChanged: _saving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _allergyStatus = value);
                                  }
                                },
                        ),
                        AnimatedSize(
                          duration: AppMotion.fast,
                          curve: AppMotion.standard,
                          child: _allergyStatus == AllergyStatus.declared
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _choices(
                                      'Dị nguyên',
                                      HealthProfile.allergenOptions,
                                      _allergens,
                                    ),
                                    const SizedBox(height: 8),
                                    const AppNoticeBanner(
                                      tone: AppBannerTone.warning,
                                      message:
                                          'Nếu dị nguyên của bạn chưa có trong danh sách, hãy chọn Chưa xác nhận.',
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _avoided,
                          enabled: !_saving,
                          maxLength: 250,
                          decoration: const InputDecoration(
                            labelText: 'Nguyên liệu cần tránh',
                            helperText:
                                'Cách nhau bằng dấu phẩy, ví dụ đậu phộng, cá hồi',
                            prefixIcon: Icon(
                              Icons.no_food_outlined,
                              size: 19,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 5. Giờ ngủ mong muốn
                  AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppSectionHeader(
                          icon: Icons.bedtime_outlined,
                          title: 'Giờ ngủ mong muốn',
                          color: AppColors.featureSleep,
                          background: AppColors.featureSleepSoft,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _pickSleepTime(start: true),
                              icon: const Icon(
                                Icons.nights_stay_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _sleepStart == null
                                    ? 'Chọn giờ ngủ'
                                    : 'Ngủ ${clockLabel(_sleepStart!)}',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _pickSleepTime(start: false),
                              icon: const Icon(
                                Icons.wb_sunny_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _sleepEnd == null
                                    ? 'Chọn giờ thức'
                                    : 'Thức ${clockLabel(_sleepEnd!)}',
                              ),
                            ),
                            if (_sleepStart != null || _sleepEnd != null)
                              TextButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _sleepStart = null;
                                        _sleepEnd = null;
                                      }),
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: const Text('Xóa giờ ngủ'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_feedback case final message?) ...[
                    const SizedBox(height: 14),
                    AppNoticeBanner(
                      message: message,
                      tone: message == 'Đã lưu hồ sơ.'
                          ? AppBannerTone.success
                          : AppBannerTone.danger,
                      liveRegion: true,
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.save_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text(_saving ? 'Đang lưu…' : 'Lưu hồ sơ'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
