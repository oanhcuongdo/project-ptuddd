import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/topic_model.dart';
import '../styles/topics_styles.dart';

/// Header chi tiết chủ đề hiển thị cấp độ A1-B2, danh mục, mô tả song ngữ và thời lượng.
class TopicDetailHeader extends StatelessWidget {
  final TopicModel topic;

  const TopicDetailHeader({
    super.key,
    required this.topic,
  });

  @override
  Widget build(BuildContext context) {
    final levelStyle = TopicsStyles.styleForLevel(topic.level);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: TopicsStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: levelStyle.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: levelStyle.border),
                ),
                child: Text(
                  topic.thumbnailIcon,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _buildBadge(
                          text: levelStyle.label,
                          bg: levelStyle.background,
                          fg: levelStyle.foreground,
                          border: levelStyle.border,
                        ),
                        _buildBadge(
                          text: topic.category,
                          bg: const Color(0xFFF1F5F9),
                          fg: AppColors.textSecondary,
                          border: const Color(0xFFE2E8F0),
                        ),
                        if (topic.isCompleted)
                          _buildBadge(
                            text: 'Đã hoàn thành',
                            bg: TopicsStyles.completedBg,
                            fg: TopicsStyles.completedFg,
                            border: TopicsStyles.completedBorder,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      topic.title,
                      style: TopicsStyles.pageTitle,
                    ),
                    if (topic.titleEn.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        topic.titleEn,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: TopicsStyles.tealDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (topic.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              topic.description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ],
          if (topic.descriptionEn.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              topic.descriptionEn,
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildMeta(
                Icons.schedule_rounded,
                'Khoảng ${topic.estimatedMinutes} phút',
              ),
              _buildMeta(
                Icons.lightbulb_outline_rounded,
                '${topic.starterCount} gợi ý câu mở đầu',
              ),
              _buildMeta(
                Icons.forum_outlined,
                '${topic.dialogueCount} lượt thoại mẫu',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({
    required String text,
    required Color bg,
    required Color fg,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildMeta(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: TopicsStyles.tealPrimary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

