import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../styles/topics_styles.dart';

/// Thanh hành động cố định ở đáy màn hình chi tiết để đánh dấu hoàn thành chủ đề.
class TopicCompletionBar extends StatelessWidget {
  final bool isCompleted;
  final bool isUpdating;
  final VoidCallback onToggleCompleted;

  const TopicCompletionBar({
    super.key,
    required this.isCompleted,
    required this.isUpdating,
    required this.onToggleCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(
          top: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCompleted
                              ? 'Bạn đã hoàn thành chủ đề này!'
                              : 'Đã luyện xong kịch bản này?',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isCompleted
                              ? 'Tiến độ đã được đồng bộ vào hồ sơ học tập.'
                              : 'Đánh dấu hoàn thành để cập nhật tiến độ A1–B2.',
                          style: TopicsStyles.metaText,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: isUpdating ? null : onToggleCompleted,
                    style: FilledButton.styleFrom(
                      backgroundColor: isCompleted
                          ? TopicsStyles.completedBg
                          : TopicsStyles.tealPrimary,
                      foregroundColor:
                          isCompleted ? TopicsStyles.completedFg : Colors.white,
                      side: isCompleted
                          ? const BorderSide(
                              color: TopicsStyles.completedBorder,
                            )
                          : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: isUpdating
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isCompleted
                                  ? TopicsStyles.completedFg
                                  : Colors.white,
                            ),
                          )
                        : Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.task_alt_rounded,
                            size: 18,
                          ),
                    label: Text(
                      isCompleted ? 'Đã hoàn thành' : 'Đánh dấu hoàn thành',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

