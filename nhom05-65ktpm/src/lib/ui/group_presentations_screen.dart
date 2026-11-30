import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_backend.dart';
import '../services/firestore_submission_repository.dart';

/// Màn hình bài thuyết trình & nhận xét mentor trong nhóm học trên Firestore (F11).
/// Tạo bài nộp hoặc nhận xét mới sẽ kích hoạt Cloud Functions gửi FCM tới nhóm.
class GroupPresentationsScreen extends StatefulWidget {
  final String groupId;
  final String groupLevel;
  final AccountProfile profile;

  const GroupPresentationsScreen({
    super.key,
    required this.groupId,
    required this.groupLevel,
    required this.profile,
  });

  @override
  State<GroupPresentationsScreen> createState() =>
      _GroupPresentationsScreenState();
}

class _GroupPresentationsScreenState extends State<GroupPresentationsScreen> {
  final _repo = FirestoreSubmissionRepository();

  Future<void> _submitPresentation() async {
    final titleCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nộp bài thuyết trình nhóm'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: titleCtrl,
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

    final title = titleCtrl.text.trim();
    titleCtrl.dispose();
    if (confirmed != true || title.isEmpty || !mounted) return;

    try {
      await _repo.createSubmission(
        groupId: widget.groupId,
        learnerUid: widget.profile.uid,
        title: title,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã gửi bài thuyết trình và báo thông báo tới nhóm.'),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Không thể gửi bài nộp.')),
        );
      }
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Vừa xong';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final isLearner = widget.profile.role == AccountRole.learner;
    return Scaffold(
      appBar: AppBar(title: Text('Thuyết trình · ${widget.groupLevel}')),
      floatingActionButton: isLearner
          ? FloatingActionButton.extended(
              onPressed: _submitPresentation,
              icon: const Icon(Icons.upload_file),
              label: const Text('Nộp bài thuyết trình'),
            )
          : null,
      body: StreamBuilder<List<GroupSubmission>>(
        stream: _repo.watchGroupSubmissions(widget.groupId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Không tải được danh sách bài thuyết trình: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final items = snapshot.data ?? const <GroupSubmission>[];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isLearner
                      ? 'Chưa có bài thuyết trình nào trong nhóm.\nBấm "Nộp bài thuyết trình" để gửi bài đầu tiên.'
                      : 'Chưa có học viên nào nộp bài thuyết trình trong nhóm này.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.campaign)),
                  title: Text(item.title),
                  subtitle: Text(
                    'Học viên: ${item.learnerUid} • ${_formatDate(item.createdAt)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => _SubmissionDiscussionScreen(
                        submission: item,
                        profile: widget.profile,
                        repo: _repo,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SubmissionDiscussionScreen extends StatefulWidget {
  final GroupSubmission submission;
  final AccountProfile profile;
  final FirestoreSubmissionRepository repo;

  const _SubmissionDiscussionScreen({
    required this.submission,
    required this.profile,
    required this.repo,
  });

  @override
  State<_SubmissionDiscussionScreen> createState() =>
      _SubmissionDiscussionScreenState();
}

class _SubmissionDiscussionScreenState
    extends State<_SubmissionDiscussionScreen> {
  final _commentCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.repo.addComment(
        submissionId: widget.submission.id,
        authorUid: widget.profile.uid,
        text: text,
      );
      _commentCtrl.clear();
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Không gửi được nhận xét.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nhận xét bài thuyết trình')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              title: Text(widget.submission.title),
              subtitle: Text('Người nộp: ${widget.submission.learnerUid}'),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SubmissionComment>>(
              stream: widget.repo.watchComments(widget.submission.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final comments = snapshot.data ?? const <SubmissionComment>[];
                if (comments.isEmpty) {
                  return const Center(
                    child: Text('Chưa có nhận xét nào. Hãy gửi phản hồi đầu tiên.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final c = comments[index];
                    final isMine = c.authorUid == widget.profile.uid;
                    return Card(
                      color: isMine
                          ? theme.colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: const Icon(Icons.comment_outlined),
                        title: Text(c.text),
                        subtitle: Text(
                          isMine ? 'Bạn (${widget.profile.displayName})' : c.authorUid,
                        ),
                      ),
                    );
                  },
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
                  if (widget.profile.role == AccountRole.mentor)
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
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send),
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
