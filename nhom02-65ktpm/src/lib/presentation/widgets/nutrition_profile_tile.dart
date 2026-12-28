import 'package:flutter/material.dart';

import '../../core/strings/app_strings.dart';
import '../../domain/entities/user_profile.dart';

String _format(double? value) =>
    value?.toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',') ?? '';

String _activityName(ActivityLevel level) => switch (level) {
  ActivityLevel.low => 'Ít vận động',
  ActivityLevel.moderate => 'Vận động vừa',
  ActivityLevel.high => 'Vận động nhiều',
};

/// Dùng cùng biểu mẫu khi đăng ký và khi cập nhật hồ sơ.
class NutritionProfileTile extends StatelessWidget {
  const NutritionProfileTile({super.key, required this.value, required this.onChanged});

  final NutritionProfile value;
  final ValueChanged<NutritionProfile> onChanged;

  @override
  Widget build(BuildContext context) {
    final summary = [
      if (value.heightCm != null) '${_format(value.heightCm)} cm',
      if (value.weightKg != null) '${_format(value.weightKg)} kg',
      if (value.targetWeightKg != null) 'Mục tiêu ${_format(value.targetWeightKg)} kg',
      if (value.activity != null) _activityName(value.activity!),
    ];
    return Card(
      child: ListTile(
        leading: Icon(Icons.straighten_outlined, color: Theme.of(context).colorScheme.primary),
        title: const Text('Số đo và vận động'),
        subtitle: Text(
          summary.isEmpty
              ? 'Thêm chiều cao, cân nặng và mức vận động (tùy chọn)'
              : summary.join(' • '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final updated = await Navigator.of(context).push<NutritionProfile>(
            MaterialPageRoute(builder: (_) => _NutritionEditor(initial: value)),
          );
          if (context.mounted && updated != null) onChanged(updated);
        },
      ),
    );
  }
}

class _NutritionEditor extends StatefulWidget {
  const _NutritionEditor({required this.initial});

  final NutritionProfile initial;

  @override
  State<_NutritionEditor> createState() => _NutritionEditorState();
}

class _NutritionEditorState extends State<_NutritionEditor> {
  final _form = GlobalKey<FormState>();
  late final _height = TextEditingController(text: _format(widget.initial.heightCm));
  late final _weight = TextEditingController(text: _format(widget.initial.weightKg));
  late final _target = TextEditingController(text: _format(widget.initial.targetWeightKg));
  late ActivityLevel? _activity = widget.initial.activity;

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _target.dispose();
    super.dispose();
  }

  double? _number(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(normalized)) return null;
    return double.tryParse(normalized);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      NutritionProfile(
        heightCm: _number(_height.text),
        weightKg: _number(_weight.text),
        targetWeightKg: _number(_target.text),
        activity: _activity,
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, String unit, int max) {
    return TextFormField(
      controller: controller,
      textInputAction: controller == _target ? TextInputAction.done : TextInputAction.next,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: unit, errorMaxLines: 2),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        final number = _number(value);
        if (number == null || number <= 0 || number > max) {
          return 'Nhập số lớn hơn 0 và không quá $max $unit.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Số đo và vận động')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bạn có thể bỏ trống hoặc xóa từng mục rồi lưu. Khi chọn ăn uống cân bằng, '
                  'ứng dụng dùng mục tiêu cân nặng và mức vận động để gợi ý bữa tiếp theo. '
                  'Chiều cao chỉ để bạn theo dõi trong hồ sơ.',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 20),
                _field(_height, 'Chiều cao', 'cm', NutritionProfile.maxHeightCm),
                const SizedBox(height: 16),
                _field(_weight, 'Cân nặng hiện tại', 'kg', NutritionProfile.maxWeightKg),
                const SizedBox(height: 16),
                _field(_target, 'Cân nặng mong muốn', 'kg', NutritionProfile.maxWeightKg),
                const SizedBox(height: 20),
                Text('Mức vận động thường ngày', style: text.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final level in ActivityLevel.values)
                      ChoiceChip(
                        label: Text(_activityName(level)),
                        selected: _activity == level,
                        onSelected: (selected) =>
                            setState(() => _activity = selected ? level : null),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _save, child: const Text(AppStrings.save)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
