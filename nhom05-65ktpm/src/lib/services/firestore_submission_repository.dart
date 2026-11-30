import 'package:cloud_firestore/cloud_firestore.dart';

/// Bài thuyết trình trong nhóm (F11), lưu tại `submissions/{submissionId}`.
class GroupSubmission {
  final String id;
  final String groupId;
  final String learnerUid;
  final String title;
  final DateTime? createdAt;

  const GroupSubmission({
    required this.id,
    required this.groupId,
    required this.learnerUid,
    required this.title,
    required this.createdAt,
  });

  factory GroupSubmission.fromDocument(
    String id,
    Map<String, dynamic> data,
  ) => GroupSubmission(
    id: id,
    groupId: data['groupId'] as String? ?? '',
    learnerUid: data['learnerUid'] as String? ?? '',
    title: data['title'] as String? ?? '',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

/// Nhận xét của mentor hoặc thành viên nhóm tại
/// `submissions/{submissionId}/comments/{commentId}`.
class SubmissionComment {
  final String id;
  final String authorUid;
  final String text;
  final DateTime? createdAt;

  const SubmissionComment({
    required this.id,
    required this.authorUid,
    required this.text,
    required this.createdAt,
  });

  factory SubmissionComment.fromDocument(
    String id,
    Map<String, dynamic> data,
  ) => SubmissionComment(
    id: id,
    authorUid: data['authorUid'] as String? ?? '',
    text: data['text'] as String? ?? '',
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

/// Thao tác Firestore cho bài thuyết trình và nhận xét nhóm (F11), kích hoạt
/// Cloud Functions gửi FCM khi có bản ghi mới.
class FirestoreSubmissionRepository {
  final FirebaseFirestore _store;

  FirestoreSubmissionRepository({FirebaseFirestore? store})
    : _store = store ?? FirebaseFirestore.instance;

  Future<void> createSubmission({
    required String groupId,
    required String learnerUid,
    required String title,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Tiêu đề bài thuyết trình không được để trống.');
    }
    await _store.collection('submissions').add({
      'groupId': groupId,
      'learnerUid': learnerUid,
      'title': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addComment({
    required String submissionId,
    required String authorUid,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nội dung nhận xét không được để trống.');
    }
    await _store
        .collection('submissions')
        .doc(submissionId)
        .collection('comments')
        .add({
          'authorUid': authorUid,
          'text': trimmed,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Stream<List<GroupSubmission>> watchGroupSubmissions(String groupId) => _store
      .collection('submissions')
      .where('groupId', isEqualTo: groupId)
      .snapshots()
      .map((snapshot) {
        final items = [
          for (final doc in snapshot.docs)
            GroupSubmission.fromDocument(doc.id, doc.data()),
        ];
        items.sort((a, b) {
          final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tb.compareTo(ta);
        });
        return items;
      });

  Stream<List<SubmissionComment>> watchComments(String submissionId) => _store
      .collection('submissions')
      .doc(submissionId)
      .collection('comments')
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map((snapshot) => [
        for (final doc in snapshot.docs)
          SubmissionComment.fromDocument(doc.id, doc.data()),
      ]);
}
