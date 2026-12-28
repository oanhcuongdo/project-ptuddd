import 'dart:io';

import 'package:english_pronunciation_app/services/mentor_submission_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempRoot;
  late MentorSubmissionService service;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('f11_submission_test_');
    service = MentorSubmissionService(baseDirectory: tempRoot);
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('nộp bài sao chép file sang lưu trữ lâu dài và lưu nhận xét mẫu', () async {
    final tempWav = File(p.join(tempRoot.path, 'temp_clip.wav'));
    await tempWav.writeAsBytes([1, 2, 3, 4, 5]);

    final saved = await service.submitRecording(
      title: 'Bài thuyết trình 1',
      note: 'Nhờ mentor xem giúp âm cuối',
      promptText: 'She sells sea shells',
      sourceAudioPath: tempWav.path,
      durationSeconds: 4,
      fileSizeBytes: 5,
    );

    // Xóa file tạm gốc nhưng file đã nộp phải còn nguyên vẹn.
    await tempWav.delete();
    expect(await File(saved.audioPath).exists(), isTrue);
    expect(saved.status, SubmissionStatus.reviewed);
    expect(saved.mentorScore, isNotNull);
    expect(saved.mentorComment, isNotEmpty);

    final loaded = await service.loadSubmissions();
    expect(loaded, hasLength(1));
    expect(loaded.single.title, 'Bài thuyết trình 1');
    expect(loaded.single.note, 'Nhờ mentor xem giúp âm cuối');
  });

  test('xóa bài nộp sẽ xóa luôn file âm thanh đã lưu', () async {
    final tempWav = File(p.join(tempRoot.path, 'temp_clip2.wav'));
    await tempWav.writeAsBytes([9, 8, 7]);

    final saved = await service.submitRecording(
      title: 'Bài test xóa',
      note: '',
      promptText: 'think',
      sourceAudioPath: tempWav.path,
      durationSeconds: 2,
      fileSizeBytes: 3,
    );

    expect(await File(saved.audioPath).exists(), isTrue);
    await service.deleteSubmission(saved.id);
    expect(await File(saved.audioPath).exists(), isFalse);
    expect(await service.loadSubmissions(), isEmpty);
  });

  test('reviewSubmission cập nhật điểm và nhận xét mentor và giới hạn 0–100', () async {
    final tempWav = File(p.join(tempRoot.path, 'temp_clip3.wav'));
    await tempWav.writeAsBytes([1, 2, 3]);

    final saved = await service.submitRecording(
      title: 'Thuyết trình tuần 6',
      note: '',
      promptText: 'How are you today',
      sourceAudioPath: tempWav.path,
      durationSeconds: 5,
      fileSizeBytes: 3,
    );

    final updated = await service.reviewSubmission(
      saved.id,
      score: 120,
      mentorName: 'Mentor Quang Anh',
      comment: 'Phát âm tốt, trôi chảy.',
    );

    expect(updated.mentorScore, 100);
    expect(updated.mentorName, 'Mentor Quang Anh');
    expect(updated.mentorComment, 'Phát âm tốt, trôi chảy.');
    expect(updated.status, SubmissionStatus.reviewed);

    final reloaded = await service.loadSubmissions();
    expect(reloaded.single.mentorScore, 100);
    expect(reloaded.single.mentorComment, 'Phát âm tốt, trôi chảy.');

    await expectLater(
      service.reviewSubmission(
        'khong_ton_tai',
        score: 80,
        mentorName: 'Mentor',
        comment: 'Test',
      ),
      throwsStateError,
    );
  });

  test('seedDemoIfEmpty tạo 2 bài mẫu khi trống và không trùng khi gọi lại', () async {
    await service.seedDemoIfEmpty();
    final first = await service.loadSubmissions();
    expect(first, hasLength(2));
    expect(
      first.where((s) => s.status == SubmissionStatus.reviewed),
      hasLength(1),
    );
    expect(
      first.where((s) => s.status == SubmissionStatus.pendingReview),
      hasLength(1),
    );

    await service.seedDemoIfEmpty();
    final second = await service.loadSubmissions();
    expect(second, hasLength(2));
  });
}

