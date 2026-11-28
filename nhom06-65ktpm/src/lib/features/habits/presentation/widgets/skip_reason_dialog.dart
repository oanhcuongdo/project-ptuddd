import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';

/// Hộp thoại chọn lý do bỏ qua thói quen có lý do chính đáng.
class SkipReasonDialog extends StatefulWidget {
  final String habitName;

  const SkipReasonDialog({super.key, required this.habitName});

  @override
  State<SkipReasonDialog> createState() => _SkipReasonDialogState();
}

class _SkipReasonDialogState extends State<SkipReasonDialog> {
  static const List<String> _suggestedReasons = [
    'Ốm / Sức khỏe không tốt',
    'Bận đột xuất / Lịch làm thay đổi',
    'Thời tiết xấu / Không thuận lợi',
    'Đi công tác / Di chuyển xa',
    'Cần thời gian hồi phục thể lực',
  ];

  String? _selectedReason = _suggestedReasons.first;
  final TextEditingController _customController = TextEditingController();
  bool _isCustom = false;

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const AppIconBadge(
            icon: Icons.pause_circle_outline_rounded,
            color: AppColors.warning,
            background: AppColors.warningSoft,
            size: 36,
            iconSize: 20,
            radius: 10,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bỏ qua "${widget.habitName}"',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bỏ qua có lý do hợp lệ sẽ không phá vỡ chuỗi kỷ luật (Streak) của bạn:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              ..._suggestedReasons.map((reason) {
                final isChosen = !_isCustom && _selectedReason == reason;
                return _buildOptionRow(
                  label: reason,
                  selected: isChosen,
                  onTap: () {
                    setState(() {
                      _isCustom = false;
                      _selectedReason = reason;
                    });
                  },
                );
              }),
              _buildOptionRow(
                label: 'Lý do khác...',
                selected: _isCustom,
                onTap: () => setState(() => _isCustom = true),
              ),
              AnimatedSize(
                duration: AppMotion.fast,
                curve: AppMotion.standard,
                child: _isCustom
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: TextField(
                          controller: _customController,
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Nhập lý do cụ thể...',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () {
            final finalReason = _isCustom
                ? (_customController.text.trim().isNotEmpty
                      ? _customController.text.trim()
                      : 'Bỏ qua có lý do')
                : (_selectedReason ?? 'Bỏ qua có lý do');
            Navigator.of(context).pop(finalReason);
          },
          child: const Text('Xác nhận bỏ qua'),
        ),
      ],
    );
  }

  Widget _buildOptionRow({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primary : AppColors.textMuted,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
