import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/ui/widgets.dart';
import '../domain/saved_word.dart';
import '../domain/sm2.dart';
import 'vocabulary_screen.dart';

// MÀN HÌNH ÔN FLASHCARD
// Luồng: lấy các thẻ đến hạn → xem mặt trước → lật thẻ → bấm mức nhớ
//        → _grade() → VocabularyRepository.review() → sang thẻ kế tiếp.

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  List<SavedWord>? _queue; // null = đang tải
  int _index = 0; // đang ở thẻ thứ mấy
  bool _flipped = false; // đã lật sang mặt nghĩa chưa
  bool _busy = false; // đang lưu, khóa bốn nút mức nhớ
  final _results = <ReviewGrade>[];

  @override
  void initState() {
    super.initState();
    // Lấy danh sách một lần rồi giữ cố định, để thẻ vừa ôn xong không làm
    // danh sách thay đổi giữa phiên.
    ref.read(vocabularyRepositoryProvider).due().then((list) {
      if (mounted) setState(() => _queue = list);
    });
  }

  /// Người học bấm Quên / Khó / Nhớ / Dễ.
  Future<void> _grade(ReviewGrade grade) async {
    final word = _queue![_index];
    setState(() => _busy = true);
    try {
      await ref.read(vocabularyRepositoryProvider).review(word.id, grade);
      _results.add(grade);
      setState(() {
        _index++;
        _flipped = false;
      });
    } catch (e) {
      showMessage('Không lưu được kết quả ôn: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ----------------------------------------------------------- Giao diện

  @override
  Widget build(BuildContext context) {
    final queue = _queue;
    final reviewing = queue != null && _index < queue.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(reviewing
            ? 'Ôn tập ${_index + 1}/${queue.length}'
            : 'Ôn tập flashcard'),
      ),
      body: _body(queue),
    );
  }

  /// Bốn trạng thái: đang tải, không có thẻ, đã ôn hết, đang ôn.
  Widget _body(List<SavedWord>? queue) {
    if (queue == null) return const LoadingView();
    if (queue.isEmpty) {
      return const EmptyState(
        icon: Icons.check_circle_outline,
        title: 'Không có từ cần ôn',
        message: 'Hãy quay lại vào ngày ôn tiếp theo theo lịch SM-2.',
      );
    }
    if (_index >= queue.length) return _Summary(results: _results);
    return _reviewing(queue[_index], queue.length);
  }

  Widget _reviewing(SavedWord word, int total) {
    // Hiện câu hát được lưu gần nhất.
    final lyric = word.contexts.isEmpty ? null : word.contexts.last;
    return SafeArea(
      child: Column(
        children: [
          LinearProgressIndicator(value: _index / total),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                key: const Key('flashcard'),
                onTap: () => setState(() => _flipped = !_flipped),
                child: _FlipCard(
                  flipped: _flipped,
                  front: _CardFront(word: word, lyric: lyric),
                  back: _CardBack(word: word, lyric: lyric),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _listenButtons(word, lyric),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _flipped ? _gradeButtons(word) : _showAnswerButton(),
          ),
        ],
      ),
    );
  }

  Widget _listenButtons(SavedWord word, WordContext? lyric) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () => ref.read(speechServiceProvider).speak(word.word),
            icon: const Icon(Icons.volume_up),
            label: const Text('Phát âm'),
          ),
          if (lyric != null)
            OutlinedButton.icon(
              onPressed: () => playWordContext(ref, lyric),
              icon: const Icon(Icons.music_note),
              label: const Text('Nghe đoạn nhạc'),
            ),
        ],
      );

  Widget _showAnswerButton() => SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const Key('show-answer'),
          onPressed: () => setState(() => _flipped = true),
          child: const Text('Xem nghĩa'),
        ),
      );

  /// Bốn nút mức nhớ, mỗi nút ghi sẵn số ngày sẽ ôn lại.
  Widget _gradeButtons(SavedWord word) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();

    // Tính thử bằng chính hàm SM-2, chưa lưu gì.
    String previewDays(ReviewGrade grade) {
      final days = Sm2.review(word.sm2, grade.quality, now).intervalDays;
      return days <= 1 ? '1 ngày' : '$days ngày';
    }

    Color background(ReviewGrade grade) => switch (grade) {
          ReviewGrade.forgot => colors.errorContainer,
          ReviewGrade.hard => colors.tertiaryContainer,
          ReviewGrade.good => colors.secondaryContainer,
          ReviewGrade.easy => colors.primaryContainer,
        };

    return Row(children: [
      for (final grade in ReviewGrade.values)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FilledButton.tonal(
              key: Key('grade-${grade.name}'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                backgroundColor: background(grade),
              ),
              onPressed: _busy ? null : () => _grade(grade),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(grade.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(previewDays(grade), style: theme.textTheme.labelSmall),
              ]),
            ),
          ),
        ),
    ]);
  }
}

/// Hiệu ứng lật thẻ: xoay từ 0 đến 180 độ, tới 90 độ thì đổi sang mặt sau.
class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.flipped,
    required this.front,
    required this.back,
  });

  final bool flipped;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: flipped ? 1 : 0),
      duration: const Duration(milliseconds: 350),
      builder: (context, progress, _) {
        final showBack = progress >= 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // tạo cảm giác chiều sâu
            ..rotateY(progress * math.pi),
          child: Transform(
            // Mặt sau phải xoay ngược lại để chữ không bị soi gương.
            alignment: Alignment.center,
            transform:
                showBack ? Matrix4.rotationY(math.pi) : Matrix4.identity(),
            child: Card(
              color:
                  showBack ? colors.secondaryContainer : colors.primaryContainer,
              child: SizedBox.expand(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: showBack ? back : front,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Mặt trước: từ tiếng Anh và câu hát.
class _CardFront extends StatelessWidget {
  const _CardFront({required this.word, required this.lyric});

  final SavedWord word;
  final WordContext? lyric;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lyric = this.lyric;
    return Column(children: [
      const SizedBox(height: 24),
      Text(word.word,
          key: const Key('card-front'),
          style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
      if (lyric != null) ...[
        const SizedBox(height: 24),
        Text('“${lyric.line}”',
            textAlign: TextAlign.center, style: text.titleMedium),
        Text(lyric.songTitle, style: text.bodySmall),
      ],
      const SizedBox(height: 24),
      Text('Chạm để lật thẻ', style: text.labelMedium),
    ]);
  }
}

/// Mặt sau: nghĩa, phiên âm, ví dụ và bản dịch câu hát.
class _CardBack extends StatelessWidget {
  const _CardBack({required this.word, required this.lyric});

  final SavedWord word;
  final WordContext? lyric;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lyric = this.lyric;
    return Column(children: [
      Text(word.meaning,
          key: const Key('card-back'),
          textAlign: TextAlign.center,
          style: text.headlineSmall),
      const SizedBox(height: 12),
      Text('${word.ipa}  ${word.pos}', style: text.titleMedium),
      if (word.example.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(word.example,
            textAlign: TextAlign.center,
            style: const TextStyle(fontStyle: FontStyle.italic)),
        Text(word.exampleVi, textAlign: TextAlign.center),
      ],
      if (lyric != null && lyric.lineVi.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(lyric.lineVi, textAlign: TextAlign.center, style: text.bodySmall),
      ],
    ]);
  }
}

/// Màn tổng kết sau khi ôn hết thẻ.
class _Summary extends StatelessWidget {
  const _Summary({required this.results});

  final List<ReviewGrade> results;

  @override
  Widget build(BuildContext context) {
    final correct = results.where((g) => g.isCorrect).length;
    return EmptyState(
      icon: Icons.celebration,
      title: 'Hoàn thành phiên ôn tập!',
      message: 'Nhớ $correct/${results.length} từ. '
          'Lịch ôn tiếp theo đã được cập nhật theo SM-2.',
      action: FilledButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Xong'),
      ),
    );
  }
}
