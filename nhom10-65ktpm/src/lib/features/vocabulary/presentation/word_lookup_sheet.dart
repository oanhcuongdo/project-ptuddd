import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../songs/domain/song.dart';
import '../data/vocabulary_repository.dart';
import '../domain/dictionary.dart';
import '../domain/saved_word.dart';

// BẢNG TRA TỪ - mở khi chạm một từ trong lời hoặc một "Từ khóa" của bài.
// Luồng: build() tra từ điển → hiện nghĩa → bấm "Lưu" → _save()
//        → VocabularyRepository.save().

/// Mở bảng tra cho [word], được chạm trong câu [line] của bài [song].
Future<void> showWordLookup(
  BuildContext context, {
  required String word,
  Song? song,
  LyricLine? line,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => WordLookupSheet(word: word, song: song, line: line),
    );

class WordLookupSheet extends ConsumerStatefulWidget {
  const WordLookupSheet({super.key, required this.word, this.song, this.line});

  final String word;
  final Song? song;
  final LyricLine? line;

  @override
  ConsumerState<WordLookupSheet> createState() => _WordLookupSheetState();
}

class _WordLookupSheetState extends ConsumerState<WordLookupSheet> {
  bool _saving = false;
  bool? _saved; // true sau khi vừa lưu trong bảng này
  bool _translating = false;
  String? _machineMeaning; // nghĩa do dịch máy trả về
  final _manualMeaning = TextEditingController(); // nghĩa người học tự nhập

  @override
  void dispose() {
    _manualMeaning.dispose();
    super.dispose();
  }

  // ------------------------------------------------------ Xử lý thao tác

  /// Dịch máy cho từ không có trong từ điển. Lần đầu phải tải gói ngôn ngữ.
  Future<void> _translateWord(String text) async {
    setState(() => _translating = true);
    final translator = ref.read(translationServiceProvider);
    try {
      if (!await translator.isModelReady()) {
        showMessage('Đang tải gói dịch Anh–Việt (một lần, cần mạng)…');
        if (!await translator.downloadModel()) {
          throw Exception('không tải được gói dịch');
        }
      }
      final result = await translator.translate(text);
      if (mounted) setState(() => _machineMeaning = result);
    } catch (e) {
      showMessage('Không dịch được: $e');
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  /// Lưu từ vào flashcard rồi báo kết quả.
  Future<void> _save(LookupResult result) async {
    final entry = result.entry;

    // Nghĩa lấy theo thứ tự ưu tiên: từ điển → dịch máy → tự nhập.
    final meaning = entry?.vi ?? _machineMeaning ?? _manualMeaning.text.trim();
    if (meaning.isEmpty) {
      showMessage('Nhập hoặc dịch nghĩa trước khi lưu');
      return;
    }

    setState(() => _saving = true);
    try {
      final outcome = await ref.read(vocabularyRepositoryProvider).save(
            lemma: result.lemma,
            ipa: entry?.ipa ?? '',
            pos: entry?.pos ?? '',
            meaning: meaning,
            example: entry?.example ?? '',
            exampleVi: entry?.exampleVi ?? '',
            context: _currentContext(),
          );
      showMessage(_outcomeMessage(outcome, result.lemma));
      if (mounted) setState(() => _saved = true);
    } catch (e) {
      showMessage('Lưu thất bại: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Câu hát đang chạm. null khi tra một "Từ khóa" không nằm trong câu nào.
  WordContext? _currentContext() {
    final song = widget.song;
    final line = widget.line;
    if (song == null || line == null) return null;
    return WordContext(
      songId: song.id,
      songTitle: song.title,
      lineIndex: line.index,
      line: line.en,
      lineVi: line.vi,
      startMs: line.start.inMilliseconds,
      endMs: line.end.inMilliseconds,
    );
  }

  String _outcomeMessage(SaveWordOutcome outcome, String lemma) =>
      switch (outcome) {
        SaveWordOutcome.created => 'Đã lưu “$lemma” vào flashcard',
        SaveWordOutcome.contextAdded => 'Đã thêm câu hát mới cho “$lemma”',
        SaveWordOutcome.alreadySaved => '“$lemma” đã có trong flashcard',
        SaveWordOutcome.restored => 'Đã khôi phục “$lemma” vào flashcard',
      };

  // ----------------------------------------------------------- Giao diện

  @override
  Widget build(BuildContext context) {
    final dictionary = ref.watch(dictionaryProvider);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: dictionary.when(
          loading: () => const SizedBox(
              height: 160, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('Không mở được từ điển: $e'),
          data: (dict) => _content(dict.lookup(widget.word)),
        ),
      ),
    );
  }

  Widget _content(LookupResult result) {
    final entry = result.entry;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _header(result),
          const SizedBox(height: 8),
          if (entry != null)
            ..._dictionaryMeaning(entry)
          else
            ..._missingMeaning(result),
          if (widget.line != null) ..._lyricLine(widget.line!),
          const SizedBox(height: 16),
          _saveButton(result),
        ],
      ),
    );
  }

  /// Từ gốc, dạng trong bài và nút nghe phát âm.
  Widget _header(LookupResult result) {
    final text = Theme.of(context).textTheme;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(result.lemma,
              key: const Key('lookup-lemma'),
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          if (result.surface != result.lemma)
            Text('Dạng trong bài: “${result.surface}”', style: text.bodySmall),
        ]),
      ),
      IconButton.filledTonal(
        tooltip: 'Nghe phát âm',
        icon: const Icon(Icons.volume_up),
        onPressed: () => ref.read(speechServiceProvider).speak(result.lemma),
      ),
    ]);
  }

  /// Phần nghĩa khi từ có trong từ điển.
  List<Widget> _dictionaryMeaning(DictionaryEntry entry) {
    final text = Theme.of(context).textTheme;
    return [
      Wrap(spacing: 8, children: [
        if (entry.ipa.isNotEmpty) Text(entry.ipa, style: text.titleMedium),
        if (entry.pos.isNotEmpty)
          Chip(label: Text(entry.pos), visualDensity: VisualDensity.compact),
      ]),
      const SizedBox(height: 8),
      Text(entry.vi, key: const Key('lookup-meaning'), style: text.titleMedium),
      if (entry.example.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Ví dụ', style: text.labelLarge),
        Text(entry.example, style: const TextStyle(fontStyle: FontStyle.italic)),
        if (entry.exampleVi.isNotEmpty)
          Text(entry.exampleVi, style: text.bodySmall),
      ],
    ];
  }

  /// Phần thay thế khi từ điển không có: tự nhập nghĩa hoặc dịch máy.
  List<Widget> _missingMeaning(LookupResult result) {
    final text = Theme.of(context).textTheme;
    return [
      Text('Từ này chưa có trong từ điển offline.', style: text.bodyMedium),
      const SizedBox(height: 8),
      if (_machineMeaning != null)
        Text('Dịch máy: $_machineMeaning', style: text.titleMedium)
      else
        Row(children: [
          Expanded(
            child: TextField(
              controller: _manualMeaning,
              decoration: const InputDecoration(labelText: 'Tự nhập nghĩa'),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed:
                _translating ? null : () => _translateWord(result.surface),
            child: Text(_translating ? 'Đang dịch…' : 'Dịch máy'),
          ),
        ]),
    ];
  }

  List<Widget> _lyricLine(LyricLine line) {
    final text = Theme.of(context).textTheme;
    return [
      const Divider(height: 24),
      Text('Trong câu hát', style: text.labelLarge),
      Text(line.en),
      if (line.vi.isNotEmpty) Text(line.vi, style: text.bodySmall),
    ];
  }

  Widget _saveButton(LookupResult result) {
    final savedWords = ref.watch(savedWordsProvider).value;
    final alreadySaved =
        _saved ?? (savedWords?.any((w) => w.id == result.lemma) ?? false);

    // Đã lưu rồi thì chỉ còn bấm được khi có câu hát để thêm ngữ cảnh.
    final nothingToAdd = alreadySaved && widget.line == null;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: const Key('lookup-save'),
        onPressed: _saving || nothingToAdd ? null : () => _save(result),
        icon: Icon(
            alreadySaved ? Icons.bookmark_added : Icons.bookmark_add_outlined),
        label: Text(alreadySaved
            ? 'Đã lưu · thêm ngữ cảnh câu này'
            : 'Lưu vào flashcard'),
      ),
    );
  }
}
