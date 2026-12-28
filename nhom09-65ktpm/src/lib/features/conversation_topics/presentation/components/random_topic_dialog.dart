import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/topic_model.dart';
import '../styles/topics_styles.dart';

/// Hộp thoại Gợi ý Chủ đề ngẫu nhiên (Random Icebreaker) kèm 1 câu mở đầu nổi bật.
class RandomTopicDialog extends StatefulWidget {
  final TopicModel initialTopic;
  final TopicModel? Function(String excludeTopicId) onPickAnother;
  final ValueChanged<TopicModel> onOpenTopic;

  const RandomTopicDialog({
    super.key,
    required this.initialTopic,
    required this.onPickAnother,
    required this.onOpenTopic,
  });

  @override
  State<RandomTopicDialog> createState() => _RandomTopicDialogState();
}

class _RandomTopicDialogState extends State<RandomTopicDialog> {
  final Random _random = Random();
  late TopicModel _currentTopic;
  int _starterIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentTopic = widget.initialTopic;
    _pickStarterIndex();
  }

  void _pickStarterIndex() {
    final count = _currentTopic.conversationStarters.length;
    _starterIndex = count > 0 ? _random.nextInt(count) : 0;
  }

  void _spinAnother() {
    final next = widget.onPickAnother(_currentTopic.id);
    if (next == null) return;
    setState(() {
      _currentTopic = next;
      _pickStarterIndex();
    });
  }

  Future<void> _copyStarter(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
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
    final levelStyle = TopicsStyles.styleForLevel(_currentTopic.level);
    final starter = _currentTopic.conversationStarters.isNotEmpty
        ? _currentTopic.conversationStarters[_starterIndex]
        : null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: AppColors.surfaceWhite,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: TopicsStyles.tealSoftBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: TopicsStyles.tealBorder),
                    ),
                    child: const Icon(
                      Icons.casino_rounded,
                      color: TopicsStyles.tealPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gợi ý chủ đề hôm nay',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Bắt đầu ngay mà không cần đắn đo chọn đề tài',
                          style: TopicsStyles.metaText,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _currentTopic.thumbnailIcon,
                          style: const TextStyle(fontSize: 28),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: levelStyle.background,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: levelStyle.border),
                          ),
                          child: Text(
                            levelStyle.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: levelStyle.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _currentTopic.title,
                      style: TopicsStyles.cardTitle.copyWith(fontSize: 17),
                    ),
                    if (_currentTopic.titleEn.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _currentTopic.titleEn,
                        style: TopicsStyles.cardSubtitle,
                      ),
                    ],
                    if (_currentTopic.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _currentTopic.description,
                        style: TopicsStyles.cardDescription,
                      ),
                    ],
                  ],
                ),
              ),
              if (starter != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: TopicsStyles.starterCardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Câu mở đầu gợi ý',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: TopicsStyles.tealDark,
                            ),
                          ),
                          InkWell(
                            onTap: () => _copyStarter(starter.textEn),
                            borderRadius: BorderRadius.circular(6),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: TopicsStyles.tealPrimary,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Sao chép',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: TopicsStyles.tealPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '"${starter.textEn}"',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      if (starter.textVi.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          starter.textVi,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _spinAnother,
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                      label: const Text('Đổi chủ đề'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TopicsStyles.tealDark,
                        side: const BorderSide(color: TopicsStyles.tealPrimary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onOpenTopic(_currentTopic);
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Mở kịch bản'),
                      style: FilledButton.styleFrom(
                        backgroundColor: TopicsStyles.tealPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

