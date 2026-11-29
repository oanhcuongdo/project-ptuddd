import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/topic_model.dart';
import '../styles/topics_styles.dart';

/// Thẻ hiển thị một lượt thoại trong chế độ Luyện Nhập Vai A/B.
/// - Lượt đối phương: hiện câu tiếng Anh (kèm dịch nếu bật).
/// - Lượt người học: ẩn tiếng Anh, chỉ hiện gợi ý tiếng Việt để tự nói rồi bấm "Hiện đáp án".
class RolePlayTurnCard extends StatelessWidget {
  final SampleDialogueLine line;
  final int turnNumber;
  final bool isUserTurn;
  final bool isRevealed;
  final bool showPartnerTranslation;
  final VoidCallback onReveal;

  const RolePlayTurnCard({
    super.key,
    required this.line,
    required this.turnNumber,
    required this.isUserTurn,
    required this.isRevealed,
    required this.showPartnerTranslation,
    required this.onReveal,
  });

  @override
  Widget build(BuildContext context) {
    final roleTitle = line.role.trim().isNotEmpty
        ? '${line.speaker.toUpperCase()} · ${line.role}'
        : 'Vai ${line.speaker.toUpperCase()}';

    return Align(
      alignment: isUserTurn ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: isUserTurn
              ? TopicsStyles.speakerBBubbleDecoration.copyWith(
                  border: Border.all(
                    color: isRevealed
                        ? TopicsStyles.tealPrimary
                        : TopicsStyles.tealBorder,
                    width: isRevealed ? 1.4 : 1,
                  ),
                )
              : TopicsStyles.speakerABubbleDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isUserTurn ? 'Lượt của bạn ($roleTitle)' : roleTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isUserTurn
                          ? TopicsStyles.tealDark
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Lượt #$turnNumber',
                    style: TopicsStyles.metaText,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!isUserTurn) _buildPartnerContent() else _buildUserContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          line.textEn,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
        ),
        if (showPartnerTranslation && line.textVi.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            line.textVi,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.38,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildUserContent() {
    if (!isRevealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TopicsStyles.tealBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.record_voice_over_rounded,
                      size: 16,
                      color: TopicsStyles.tealPrimary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Hãy thử nói câu tiếng Anh theo gợi ý:',
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        color: TopicsStyles.tealDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  line.textVi.isNotEmpty
                      ? line.textVi
                      : 'Tự diễn đạt câu trả lời phù hợp với tình huống trên.',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onReveal,
            icon: const Icon(Icons.visibility_rounded, size: 17),
            label: const Text('Hiện đáp án mẫu'),
            style: OutlinedButton.styleFrom(
              foregroundColor: TopicsStyles.tealDark,
              side: const BorderSide(color: TopicsStyles.tealPrimary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          line.textEn,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: TopicsStyles.tealDark,
            height: 1.4,
          ),
        ),
        if (line.textVi.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            line.textVi,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.38,
            ),
          ),
        ],
      ],
    );
  }
}

