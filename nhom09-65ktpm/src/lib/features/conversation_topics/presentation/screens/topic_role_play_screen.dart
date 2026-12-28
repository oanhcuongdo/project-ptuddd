import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../data/models/topic_model.dart';
import '../components/role_play_turn_card.dart';
import '../providers/topics_provider.dart';
import '../styles/topics_styles.dart';

/// Màn hình Chế độ Luyện Nhập Vai Tương Tác (Interactive Role-Play A/B).
class TopicRolePlayScreen extends StatefulWidget {
  final TopicModel topic;

  const TopicRolePlayScreen({
    super.key,
    required this.topic,
  });

  @override
  State<TopicRolePlayScreen> createState() => _TopicRolePlayScreenState();
}

class _TopicRolePlayScreenState extends State<TopicRolePlayScreen> {
  final ScrollController _scrollController = ScrollController();

  String _selectedRole = 'B';
  int _visibleTurnIndex = 0;
  final Set<int> _revealedTurns = <int>{};
  bool _showPartnerTranslation = true;

  List<SampleDialogueLine> get _lines => widget.topic.sampleDialogues;

  String _roleLabelFor(String speaker) {
    for (final line in _lines) {
      if (line.speaker.trim().toUpperCase() == speaker &&
          line.role.trim().isNotEmpty) {
        return 'Vai $speaker (${line.role.trim()})';
      }
    }
    return 'Vai $speaker';
  }

  void _selectRole(String role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
      _visibleTurnIndex = 0;
      _revealedTurns.clear();
    });
  }

  void _restart() {
    setState(() {
      _visibleTurnIndex = 0;
      _revealedTurns.clear();
    });
  }

  void _nextTurn() {
    if (_visibleTurnIndex >= _lines.length - 1) return;
    setState(() {
      _visibleTurnIndex++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _finishAndMarkCompleted() async {
    final provider = context.read<TopicsProvider>();
    final uid = context.read<AuthProvider>().currentProfile?.userId;
    final current = provider.findById(widget.topic.id) ?? widget.topic;

    if (!current.isCompleted) {
      await provider.toggleTopicCompleted(current.id, userId: uid);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Tuyệt vời! Bạn đã hoàn thành bài luyện nhập vai.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: TopicsStyles.tealDark,
        ),
      );
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _lines.length;
    final currentStep = total == 0 ? 0 : _visibleTurnIndex + 1;
    final progress = total == 0 ? 0.0 : currentStep / total;
    final isLastTurn = total == 0 || _visibleTurnIndex >= total - 1;

    return Scaffold(
      backgroundColor: AppColors.scaffoldMobile,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          'Nhập vai: ${widget.topic.title}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: ActionChip(
                onPressed: () => setState(
                  () => _showPartnerTranslation = !_showPartnerTranslation,
                ),
                avatar: Icon(
                  _showPartnerTranslation
                      ? Icons.translate_rounded
                      : Icons.visibility_off_outlined,
                  size: 16,
                  color: TopicsStyles.tealDark,
                ),
                label: Text(
                  _showPartnerTranslation ? 'Hiện dịch' : 'Ẩn dịch',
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
      body: total == 0
          ? const Center(
              child: Text(
                'Chủ đề này chưa có kịch bản hội thoại để nhập vai.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          : Column(
              children: [
                _buildTopControls(currentStep, total, progress),
                Expanded(
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: currentStep,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final line = _lines[index];
                      final isUserTurn =
                          line.speaker.trim().toUpperCase() == _selectedRole;
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: RolePlayTurnCard(
                            line: line,
                            turnNumber: index + 1,
                            isUserTurn: isUserTurn,
                            isRevealed: _revealedTurns.contains(index),
                            showPartnerTranslation: _showPartnerTranslation,
                            onReveal: () =>
                                setState(() => _revealedTurns.add(index)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: total == 0
          ? null
          : _buildBottomActionBar(isLastTurn: isLastTurn),
    );
  }

  Widget _buildTopControls(int currentStep, int total, double progress) {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceWhite,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Bạn muốn đóng vai:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  ChoiceChip(
                    selected: _selectedRole == 'A',
                    onSelected: (_) => _selectRole('A'),
                    label: Text(_roleLabelFor('A')),
                    showCheckmark: false,
                    backgroundColor: const Color(0xFFF8FAFC),
                    surfaceTintColor: Colors.transparent,
                    selectedColor: TopicsStyles.tealPillBg,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _selectedRole == 'A'
                          ? TopicsStyles.tealDark
                          : AppColors.textSecondary,
                    ),
                    side: BorderSide(
                      color: _selectedRole == 'A'
                          ? TopicsStyles.tealPrimary
                          : AppColors.divider,
                    ),
                  ),
                  ChoiceChip(
                    selected: _selectedRole == 'B',
                    onSelected: (_) => _selectRole('B'),
                    label: Text(_roleLabelFor('B')),
                    showCheckmark: false,
                    backgroundColor: const Color(0xFFF8FAFC),
                    surfaceTintColor: Colors.transparent,
                    selectedColor: TopicsStyles.tealPillBg,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _selectedRole == 'B'
                          ? TopicsStyles.tealDark
                          : AppColors.textSecondary,
                    ),
                    side: BorderSide(
                      color: _selectedRole == 'B'
                          ? TopicsStyles.tealPrimary
                          : AppColors.divider,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tiến độ hội thoại: Lượt $currentStep / $total',
                    style: TopicsStyles.metaText,
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: TopicsStyles.tealDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    TopicsStyles.tealPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionBar({required bool isLastTurn}) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _restart,
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Luyện lại'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isLastTurn
                          ? _finishAndMarkCompleted
                          : _nextTurn,
                      icon: Icon(
                        isLastTurn
                            ? Icons.check_circle_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        isLastTurn
                            ? 'Hoàn thành bài nhập vai'
                            : 'Lượt tiếp theo',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: TopicsStyles.tealPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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

