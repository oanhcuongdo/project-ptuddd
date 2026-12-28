import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/topic_model.dart';
import '../styles/topics_styles.dart';

/// Bong bóng hiển thị một lượt thoại trong kịch bản mẫu giữa 2 nhân vật (A / B).
class TopicDialogueBubble extends StatelessWidget {
  final SampleDialogueLine line;
  final bool showTranslation;

  const TopicDialogueBubble({
    super.key,
    required this.line,
    this.showTranslation = true,
  });

  bool get _isSpeakerB => line.speaker.trim().toUpperCase() == 'B';

  Future<void> _copyLine(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: line.textEn));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Đã sao chép câu thoại vào bộ nhớ tạm.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: TopicsStyles.tealDark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isRight = _isSpeakerB;
    final speakerLabel = line.role.trim().isNotEmpty
        ? '${line.speaker.toUpperCase()} · ${line.role}'
        : 'Nhân vật ${line.speaker.toUpperCase()}';

    final avatar = CircleAvatar(
      radius: 15,
      backgroundColor:
          isRight ? TopicsStyles.tealPrimary : const Color(0xFFE2E8F0),
      child: Text(
        line.speaker.trim().isNotEmpty
            ? line.speaker.trim()[0].toUpperCase()
            : 'A',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: isRight ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );

    final bubble = Flexible(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: isRight
              ? TopicsStyles.speakerBBubbleDecoration
              : TopicsStyles.speakerABubbleDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      speakerLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isRight
                            ? TopicsStyles.tealDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _copyLine(context),
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              SelectableText(
                line.textEn,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
              if (showTranslation && line.textVi.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  line.textVi,
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppColors.textSecondary,
                    height: 1.38,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Row(
      mainAxisAlignment:
          isRight ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: isRight
          ? [bubble, const SizedBox(width: 8), avatar]
          : [avatar, const SizedBox(width: 8), bubble],
    );
  }
}

