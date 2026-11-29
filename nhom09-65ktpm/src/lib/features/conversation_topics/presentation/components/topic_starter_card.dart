import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/topic_model.dart';
import '../styles/topics_styles.dart';

/// Thẻ hiển thị một câu gợi ý mở đầu hội thoại song ngữ kèm mẹo sử dụng & nút sao chép nhanh.
class TopicStarterCard extends StatelessWidget {
  final int index;
  final ConversationStarter starter;
  final bool showTranslation;
  final VoidCallback? onCopied;

  const TopicStarterCard({
    super.key,
    required this.index,
    required this.starter,
    this.showTranslation = true,
    this.onCopied,
  });

  Future<void> _copyStarter(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: starter.textEn));
    if (onCopied != null) {
      onCopied!();
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Đã sao chép câu mở đầu vào bộ nhớ tạm.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: TopicsStyles.tealDark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: TopicsStyles.starterCardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TopicsStyles.tealPillBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: TopicsStyles.tealDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  starter.textEn,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                if (showTranslation && starter.textVi.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    starter.textVi,
                    style: const TextStyle(
                      fontSize: 13.2,
                      color: AppColors.textSecondary,
                      height: 1.38,
                    ),
                  ),
                ],
                if (starter.tip.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: TopicsStyles.tealSoftBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.tips_and_updates_outlined,
                            size: 14,
                            color: TopicsStyles.tealDark,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            starter.tip,
                            style: const TextStyle(
                              fontSize: 12.2,
                              color: TopicsStyles.tealDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: () => _copyStarter(context),
            tooltip: 'Sao chép câu mở đầu',
            icon: const Icon(
              Icons.copy_rounded,
              size: 18,
              color: TopicsStyles.tealPrimary,
            ),
            style: IconButton.styleFrom(
              backgroundColor: TopicsStyles.tealSoftBg,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

