import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../scoring/rate.dart';
import '../services/group_matcher.dart';

// shortcut: Dữ liệu gom nhóm và thuyết trình lưu trên bộ nhớ tạm cho chế độ demo offline; bản thật đồng bộ Firestore khi bật FIREBASE_ENABLED=true.

/// Màn hình demo offline cho F10 (Gom nhóm 4–6 người theo Rate) và F11 (Thuyết trình nhóm).
class DemoGroupScreen extends StatefulWidget {
  final User user;
  final Stats stats;

  const DemoGroupScreen({
    super.key,
    required this.user,
    required this.stats,
  });

  @override
  State<DemoGroupScreen> createState() => _DemoGroupScreenState();
}

class _DemoGroupScreenState extends State<DemoGroupScreen> {
  bool _isMentorView = false;
  late final Map<String, List<_DemoPresentation>> _presentationsByGroup = {
    Level.elementary.label: [
      _DemoPresentation(
        id: 'demo_p_el_1',
        title: 'My daily study routine (1m20s)',
        authorName: 'Lan Anh',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        comments: [
          _DemoComment(
            authorName: 'Mentor Lan',
            isMentor: true,
            text:
                'Nhận xét mentor:\n'
                '- Phát âm: 17/25\n'
                '- Trôi chảy: 16/25\n'
                '- Nội dung: 20/25\n'
                '- Cấu trúc: 18/25\n'
                'Góp ý: Nói chậm vừa phải, cần chú ý nối âm và âm cuối /s/ trong động từ.',
          ),
        ],
      ),
      _DemoPresentation(
        id: 'demo_p_el_2',
        title: 'My hometown & favorite food (1m15s)',
        authorName: 'Tuấn Kiệt',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        comments: [],
      ),
    ],
    Level.intermediate.label: [
      _DemoPresentation(
        id: 'demo_p_int_1',
        title: 'Introduce myself & career goal (1m30s)',
        authorName: 'Hoàng Nam',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        comments: [
          _DemoComment(
            authorName: 'Mentor Hùng',
            isMentor: true,
            text:
                'Nhận xét mentor:\n'
                '- Phát âm: 21/25\n'
                '- Trôi chảy: 20/25\n'
                '- Nội dung: 22/25\n'
                '- Cấu trúc: 21/25\n'
                'Góp ý: Bố cục 3 phần rõ ràng, ngữ điệu tự nhiên. Luyện thêm cặp âm /θ/ và /ð/.',
          ),
          _DemoComment(
            authorName: 'Thu Hà',
            isMentor: false,
            text: 'Phần kết nối giữa kinh nghiệm và mục tiêu nghề nghiệp rất mạch lạc!',
          ),
        ],
      ),
      _DemoPresentation(
        id: 'demo_p_int_2',
        title: 'Why teamwork matters in software projects (1m50s)',
        authorName: 'Quốc Bảo',
        createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
        comments: [],
      ),
    ],
  };

  List<LearnerCandidate> _buildDemoCandidates() => [
    LearnerCandidate(
      uid: 'current_user',
      displayName: '${widget.user.name} (Bạn)',
      rate: widget.stats.rate,
    ),
    const LearnerCandidate(
      uid: 'demo_u2',
      displayName: 'Hoàng Nam',
      rate: Rate(78, Level.intermediate, 16),
    ),
    const LearnerCandidate(
      uid: 'demo_u3',
      displayName: 'Thu Hà',
      rate: Rate(74, Level.intermediate, 14),
    ),
    const LearnerCandidate(
      uid: 'demo_u4',
      displayName: 'Quốc Bảo',
      rate: Rate(82, Level.intermediate, 19),
    ),
    const LearnerCandidate(
      uid: 'demo_u5',
      displayName: 'Ngọc Linh',
      rate: Rate(71, Level.intermediate, 12),
    ),
    const LearnerCandidate(
      uid: 'demo_u6',
      displayName: 'Lan Anh',
      rate: Rate(58, Level.elementary, 13),
    ),
    const LearnerCandidate(
      uid: 'demo_u7',
      displayName: 'Tuấn Kiệt',
      rate: Rate(64, Level.elementary, 15),
    ),
    const LearnerCandidate(
      uid: 'demo_u8',
      displayName: 'Thảo Vy',
      rate: Rate(53, Level.elementary, 11),
    ),
    const LearnerCandidate(
      uid: 'demo_u9',
      displayName: 'Đức Anh',
      rate: Rate(61, Level.elementary, 12),
    ),
    const LearnerCandidate(
      uid: 'demo_u10',
      displayName: 'Khánh Linh',
      rate: Rate(89, Level.advanced, 18),
    ),
    const LearnerCandidate(
      uid: 'demo_u11',
      displayName: 'Gia Huy',
      rate: Rate(91, Level.advanced, 20),
    ),
    const LearnerCandidate(
      uid: 'demo_u12',
      displayName: 'Bảo Ngọc',
      rate: null,
    ),
  ];

  String _waitingReason(
    LearnerCandidate learner,
    List<LearnerCandidate> allWaiting,
  ) {
    final rate = learner.rate;
    if (rate == null) {
      return 'Chưa đủ $minAttemptsForRate lượt nói để xếp band Rate';
    }
    final sameBandCount = allWaiting
        .where((c) => c.rate?.level == rate.level)
        .length;
    return 'Rate ${rate.value.toStringAsFixed(0)} (${rate.level.label}) · '
        'mới có $sameBandCount người chờ cùng mức (cần tối thiểu 4 người/nhóm)';
  }

  void _openGroupPresentations(StudyGroupSuggestion group) {
    final items = _presentationsByGroup.putIfAbsent(
      group.level.label,
      () => <_DemoPresentation>[],
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _DemoGroupPresentationsScreen(
          group: group,
          currentUserName: widget.user.name,
          isMentorView: _isMentorView,
          presentations: items,
          onChanged: () {
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = suggestStudyGroups(
      learners: _buildDemoCandidates(),
      mentorUids: const ['Mentor Lan', 'Mentor Hùng'],
    );
    final userRate = widget.stats.rate;

    return Scaffold(
      appBar: AppBar(title: const Text('Nhóm học & Thuyết trình (Demo)')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chế độ dữ liệu mẫu offline (F10 · F11)',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    userRate == null
                        ? 'Bạn (${widget.user.name}) chưa đủ $minAttemptsForRate lượt nói nên đang ở danh sách chờ.'
                        : 'Rate của bạn (${widget.user.name}): ${userRate.value.toStringAsFixed(0)} · '
                              'Band ${userRate.level.label} (${userRate.attempts} lượt).',
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.school),
                        label: Text('Xem vai trò Học viên'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.assignment_ind),
                        label: Text('Xem vai trò Mentor'),
                      ),
                    ],
                    selected: {_isMentorView},
                    onSelectionChanged: (sel) =>
                        setState(() => _isMentorView = sel.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Các nhóm đã ghép (${result.groups.length} nhóm · 4–6 người/nhóm)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          for (final group in result.groups)
            _MatchedGroupCard(
              group: group,
              presentationCount:
                  (_presentationsByGroup[group.level.label] ?? const []).length,
              onOpenPresentations: () => _openGroupPresentations(group),
            ),
          const SizedBox(height: 14),
          Text(
            'Danh sách chờ ghép nhóm (${result.waitingForGroup.length} người)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                for (final waiting in result.waitingForGroup)
                  ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        waiting.uid == 'current_user'
                            ? Icons.person_pin
                            : Icons.hourglass_empty,
                      ),
                    ),
                    title: Text(waiting.displayName),
                    subtitle: Text(
                      _waitingReason(waiting, result.waitingForGroup),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchedGroupCard extends StatelessWidget {
  final StudyGroupSuggestion group;
  final int presentationCount;
  final VoidCallback onOpenPresentations;

  const _MatchedGroupCard({
    required this.group,
    required this.presentationCount,
    required this.onOpenPresentations,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Nhóm ${group.level.label}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text('${group.learners.length} học viên')),
              ],
            ),
            Text(
              'Phụ trách: ${group.mentorUid}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 18),
            for (final learner in group.learners)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(
                      learner.uid == 'current_user'
                          ? Icons.star
                          : Icons.person_outline,
                      size: 18,
                      color: learner.uid == 'current_user'
                          ? theme.colorScheme.primary
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        learner.displayName,
                        style: learner.uid == 'current_user'
                            ? const TextStyle(fontWeight: FontWeight.w600)
                            : null,
                      ),
                    ),
                    Text(
                      'Rate ${learner.rate!.value.toStringAsFixed(0)} · ${learner.rate!.attempts} lượt',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: onOpenPresentations,
              icon: const Icon(Icons.campaign_outlined),
              label: Text('Bài thuyết trình nhóm ($presentationCount)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoPresentation {
  final String id;
  final String title;
  final String authorName;
  final DateTime createdAt;
  final List<_DemoComment> comments;

  _DemoPresentation({
    required this.id,
    required this.title,
    required this.authorName,
    required this.createdAt,
    required this.comments,
  });
}

class _DemoComment {
  final String authorName;
  final bool isMentor;
  final String text;

  const _DemoComment({
    required this.authorName,
    required this.isMentor,
    required this.text,
  });
}

class _DemoGroupPresentationsScreen extends StatefulWidget {
  final StudyGroupSuggestion group;
  final String currentUserName;
  final bool isMentorView;
  final List<_DemoPresentation> presentations;
  final VoidCallback onChanged;

  const _DemoGroupPresentationsScreen({
    required this.group,
    required this.currentUserName,
    required this.isMentorView,
    required this.presentations,
    required this.onChanged,
  });

  @override
  State<_DemoGroupPresentationsScreen> createState() =>
      _DemoGroupPresentationsScreenState();
}

class _DemoGroupPresentationsScreenState
    extends State<_DemoGroupPresentationsScreen> {
  Future<void> _submitPresentation() async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nộp bài thuyết trình nhóm'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Chủ đề / tóm tắt bài nói (1–2 phút)',
              hintText: 'VD: Introduce myself & my career goal (1m30s)',
              border: OutlineInputBorder(),
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Vui lòng nhập chủ đề bài thuyết trình.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    final title = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || title.isEmpty || !mounted) return;

    setState(() {
      widget.presentations.insert(
        0,
        _DemoPresentation(
          id: 'demo_p_${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          authorName: '${widget.currentUserName} (Bạn)',
          createdAt: DateTime.now(),
          comments: <_DemoComment>[],
        ),
      );
    });
    widget.onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã thêm bài thuyết trình vào nhóm mẫu.')),
    );
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Thuyết trình · ${widget.group.level.label}')),
      floatingActionButton: !widget.isMentorView
          ? FloatingActionButton.extended(
              onPressed: _submitPresentation,
              icon: const Icon(Icons.upload_file),
              label: const Text('Nộp bài thuyết trình'),
            )
          : null,
      body: widget.presentations.isEmpty
          ? const Center(
              child: Text('Chưa có bài thuyết trình nào trong nhóm này.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: widget.presentations.length,
              itemBuilder: (context, index) {
                final item = widget.presentations[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.campaign)),
                    title: Text(item.title),
                    subtitle: Text(
                      '${item.authorName} • ${_formatDate(item.createdAt)} • ${item.comments.length} nhận xét',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => _DemoSubmissionDiscussionScreen(
                            presentation: item,
                            currentUserName: widget.currentUserName,
                            mentorName: widget.group.mentorUid,
                            isMentorView: widget.isMentorView,
                          ),
                        ),
                      );
                      if (mounted) {
                        setState(() {});
                        widget.onChanged();
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}

class _DemoSubmissionDiscussionScreen extends StatefulWidget {
  final _DemoPresentation presentation;
  final String currentUserName;
  final String mentorName;
  final bool isMentorView;

  const _DemoSubmissionDiscussionScreen({
    required this.presentation,
    required this.currentUserName,
    required this.mentorName,
    required this.isMentorView,
  });

  @override
  State<_DemoSubmissionDiscussionScreen> createState() =>
      _DemoSubmissionDiscussionScreenState();
}

class _DemoSubmissionDiscussionScreenState
    extends State<_DemoSubmissionDiscussionScreen> {
  final _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _applyRubricTemplate() {
    _commentCtrl.text =
        'Nhận xét mentor:\n'
        '- Phát âm: .../25\n'
        '- Trôi chảy: .../25\n'
        '- Nội dung: .../25\n'
        '- Cấu trúc: .../25\n'
        'Góp ý: ';
  }

  void _send() {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      widget.presentation.comments.add(
        _DemoComment(
          authorName: widget.isMentorView
              ? '${widget.mentorName} (Bạn)'
              : '${widget.currentUserName} (Bạn)',
          isMentor: widget.isMentorView,
          text: text,
        ),
      );
      _commentCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final comments = widget.presentation.comments;
    return Scaffold(
      appBar: AppBar(title: const Text('Nhận xét bài thuyết trình')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              title: Text(widget.presentation.title),
              subtitle: Text('Người nộp: ${widget.presentation.authorName}'),
            ),
          ),
          Expanded(
            child: comments.isEmpty
                ? const Center(
                    child: Text('Chưa có nhận xét nào. Hãy gửi phản hồi đầu tiên.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: comments.length,
                    itemBuilder: (context, index) {
                      final c = comments[index];
                      return Card(
                        color: c.isMentor
                            ? theme.colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(
                            c.isMentor
                                ? Icons.verified_user_outlined
                                : Icons.comment_outlined,
                          ),
                          title: Text(c.text),
                          subtitle: Text(c.authorName),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.isMentorView)
                    TextButton.icon(
                      onPressed: _applyRubricTemplate,
                      icon: const Icon(Icons.checklist, size: 18),
                      label: const Text('Chèn mẫu chấm 4 tiêu chí'),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Nhập nhận xét hoặc góp ý...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Gửi nhận xét',
                        onPressed: _send,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
