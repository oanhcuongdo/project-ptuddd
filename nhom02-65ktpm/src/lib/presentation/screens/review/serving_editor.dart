import 'package:flutter/material.dart';

import '../../../domain/entities/serving.dart';
import '../../utils/serving_labels.dart';

/// Chọn nhanh cách gọi. Chi tiết cỡ ly và tỷ lệ của quán là tùy chọn.
class ServingEditor extends StatelessWidget {
  const ServingEditor({
    super.key,
    required this.serving,
    required this.isDrink,
    required this.planning,
    required this.onChanged,
  });

  final Serving serving;
  final bool isDrink;
  final bool planning;
  final ValueChanged<Serving> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final portions = _choices<Portion>(
      context,
      'Khẩu phần',
      {for (final p in Portion.values) p: p.label},
      serving.portion,
      (v) => onChanged(serving.copyWith(portion: v)),
    );
    if (!isDrink) return portions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _choices<bool?>(
          context,
          planning ? 'Bạn định gọi thế nào?' : 'Bạn đã gọi thế nào?',
          const {true: 'Giảm đường', false: 'Giữ nguyên', null: 'Chưa rõ'},
          serving.reducedSugar,
          (v) => onChanged(serving.withReduction(v)),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          title: Text('Cỡ ly, mức đường và khẩu phần', style: text.labelLarge),
          subtitle: serving.summary.isEmpty ? null : Text(serving.summary),
          children: [
            _choices<DrinkSize>(
              context,
              'Cỡ ly',
              const {
                DrinkSize.unknown: 'Chưa rõ',
                DrinkSize.small: 'S',
                DrinkSize.medium: 'M',
                DrinkSize.large: 'L',
              },
              serving.size,
              (v) => onChanged(serving.copyWith(size: v)),
            ),
            const SizedBox(height: 8),
            _choices<SugarChoice>(
              context,
              'Mức đường theo công thức của quán',
              {
                SugarChoice.unknown: 'Chưa rõ',
                for (final s in SugarChoice.values.skip(1)) s: '${s.value}%',
              },
              serving.sugar,
              (v) => onChanged(serving.copyWith(sugar: v)),
            ),
            Text(
              'Tỷ lệ do quán quy ước. Ngay cả ở mức 0%, các thành phần khác vẫn có thể chứa đường.',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            portions,
          ],
        ),
      ],
    );
  }

  Widget _choices<T>(
    BuildContext context,
    String title,
    Map<T, String> choices,
    T value,
    ValueChanged<T> onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          children: [
            for (final choice in choices.entries)
              ChoiceChip(
                label: Text(choice.value),
                selected: choice.key == value,
                visualDensity: VisualDensity.compact,
                onSelected: (selected) {
                  if (selected) onSelect(choice.key);
                },
              ),
          ],
        ),
      ],
    );
  }
}
