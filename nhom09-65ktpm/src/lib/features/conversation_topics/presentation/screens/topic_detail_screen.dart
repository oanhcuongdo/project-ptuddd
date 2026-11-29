import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../data/models/topic_model.dart';
import '../components/topic_completion_bar.dart';
import '../components/topic_detail_header.dart';
import '../components/topic_dialogue_bubble.dart';
import '../components/topic_starter_card.dart';
import '../providers/topics_provider.dart';
import '../styles/topics_styles.dart';
import 'topic_role_play_screen.dart';

/// Màn hình Chi tiết Chủ đề: hiển thị gợi ý câu mở đầu & kịch bản hội thoại mẫu A/B.
class TopicDetailScreen extends StatefulWidget {
  final TopicModel initialTopic;

  const TopicDetailScreen({
    super.key,
    required this.initialTopic,
  });

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  bool _showTranslation = true;

  @override
  Widget build(BuildContext context) {
    final topicsProvider = context.watch<TopicsProvider>();
    final uid = context.select<AuthProvider, String?>(
      (auth) => auth.currentProfile?.userId,
    );
    final topic =
        topicsProvider.findById(widget.initialTopic.id) ?? widget.initialTopic;
    final isUpdating = topicsProvider.isUpdatingTopic(topic.id);

    return Scaffold(
      backgroundColor: AppColors.scaffoldMobile,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          topic.title,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: ActionChip(
                onPressed: () =>
                    setState(() => _showTranslation = !_showTranslation),
                avatar: Icon(
                  _showTranslation
                      ? Icons.translate_rounded
                      : Icons.visibility_off_outlined,
                  size: 16,
                  color: TopicsStyles.tealDark,
                ),
                label: Text(
                  _showTranslation ? 'Đang hiện dịch' : 'Đang ẩn dịch',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: TopicsStyles.tealDark,
                  ),
                ),
                backgroundColor: TopicsStyles.tealSoftBg,
                side: const BorderSide(color: TopicsStyles.tealBorder),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TopicDetailHeader(topic: topic),
                const SizedBox(height: 22),
                _buildSectionHeader(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'Gợi ý câu mở đầu hội thoại',
                  subtitle:
                      'Chạm biểu tượng sao chép để dùng ngay trong phòng chat hoặc luyện nói.',
                ),
                const SizedBox(height: 12),
                if (topic.conversationStarters.isEmpty)
                  _buildEmptySection('Chủ đề này chưa có câu gợi ý mở đầu.')
                else
                  ...List.generate(topic.conversationStarters.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TopicStarterCard(
                        index: index,
                        starter: topic.conversationStarters[index],
                        showTranslation: _showTranslation,
                      ),
                    );
                  }),
                const SizedBox(height: 18),
                _buildSectionHeader(
                  icon: Icons.forum_outlined,
                  title: 'Kịch bản hội thoại mẫu (Vai A – Vai B)',
                  subtitle:
                      'Đọc theo lượt hoặc bấm "Luyện nhập vai" để tự luyện phản xạ tiếng Anh.',
                  trailing: topic.sampleDialogues.isEmpty
                      ? null
                      : FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TopicRolePlayScreen(topic: topic),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.record_voice_over_rounded,
                            size: 16,
                          ),
                          label: const Text('Luyện nhập vai'),
                          style: FilledButton.styleFrom(
                            backgroundColor: TopicsStyles.tealPrimary,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                if (topic.sampleDialogues.isEmpty)
                  _buildEmptySection('Chủ đề này chưa có kịch bản hội thoại mẫu.')
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: TopicsStyles.filterSurfaceDecoration,
                    child: Column(
                      children: topic.sampleDialogues.map((line) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TopicDialogueBubble(
                            line: line,
                            showTranslation: _showTranslation,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: TopicCompletionBar(
        isCompleted: topic.isCompleted,
        isUpdating: isUpdating,
        onToggleCompleted: () => topicsProvider.toggleTopicCompleted(
          topic.id,
          userId: uid,
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: TopicsStyles.tealPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: TopicsStyles.detailSectionTitle),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(subtitle, style: TopicsStyles.metaText),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing,
        ],
      ],
    );
  }

  Widget _buildEmptySection(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: TopicsStyles.filterSurfaceDecoration,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

