import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/providers.dart';
import '../../../core/router.dart';
import '../../../core/ui/widgets.dart';
import '../../player/presentation/player_controller.dart';
import '../domain/saved_word.dart';

// MÀN HÌNH DANH SÁCH TỪ ĐÃ LƯU
// Theo dõi savedWordsProvider nên tự cập nhật khi lưu, ôn hoặc xóa từ.
// * VocabularyScreen: ô tìm kiếm, lọc theo bài hát, danh sách, nút "Ôn".
// * _WordTile: một dòng trong danh sách, vuốt trái để xóa.
// * _WordDetail: bảng chi tiết khi chạm vào một từ.

/// Lọc theo nội dung tìm ([query], so với từ và nghĩa) và theo bài hát.
List<SavedWord> filterWords(List<SavedWord> words, {String query = '', String? songId}) {
  final q = query.trim().toLowerCase();
  return words.where((w) {
    if (songId != null && !w.songIds.contains(songId)) return false;
    if (q.isEmpty) return true;
    return w.word.contains(q) || w.meaning.toLowerCase().contains(q);
  }).toList();
}

/// Phát lại đúng đoạn nhạc chứa từ, nhờ mốc thời gian lưu cùng câu hát.
Future<void> playWordContext(WidgetRef ref, WordContext c) async {
  final song = await ref.read(songRepositoryProvider).byId(c.songId);
  if (song == null) {
    showMessage('Bài hát không còn trong thư viện');
    return;
  }
  final player = ref.read(playerControllerProvider.notifier);
  await player.open(song);
  await player.playSegment(
    Duration(milliseconds: c.startMs),
    Duration(milliseconds: c.endMs),
  );
}

class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key});

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  String _query = '';
  String? _songId; // null = tất cả bài hát

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(savedWordsProvider);
    final dueCount = (ref.watch(dueWordsProvider).value ?? const []).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Từ vựng')),
      floatingActionButton: dueCount == 0 ? null : _reviewButton(dueCount),
      body: words.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (all) => all.isEmpty ? _emptyDeck() : _wordList(all, dueCount),
      ),
    );
  }

  Widget _reviewButton(int dueCount) => FloatingActionButton.extended(
        key: const Key('start-review'),
        onPressed: () => context.push(Routes.review),
        icon: const Icon(Icons.style),
        label: Text('Ôn $dueCount từ'),
      );

  Widget _emptyDeck() => EmptyState(
        icon: Icons.bookmark_border,
        title: 'Chưa có từ nào',
        message: 'Mở một bài hát, chạm vào từ trong lời và chọn “Lưu vào flashcard”.',
        action: FilledButton.tonal(
          onPressed: () => context.go(Routes.songs),
          child: const Text('Đến thư viện bài hát'),
        ),
      );

  Widget _wordList(List<SavedWord> all, int dueCount) {
    final shown = filterWords(all, query: _query, songId: _songId);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: TextField(
            key: const Key('vocab-search'),
            decoration: const InputDecoration(
              hintText: 'Tìm từ hoặc nghĩa',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(child: _songFilter(all)),
            const SizedBox(width: 12),
            Text('${shown.length}/${all.length} từ · $dueCount cần ôn',
                style: Theme.of(context).textTheme.labelMedium),
          ]),
        ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyState(
                  icon: Icons.search_off, title: 'Không tìm thấy từ phù hợp')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => _WordTile(word: shown[i]),
                ),
        ),
      ],
    );
  }

  /// Danh sách chọn bài hát, chỉ gồm các bài đã lưu từ.
  Widget _songFilter(List<SavedWord> all) {
    final titleById = <String, String>{
      for (final w in all)
        for (final c in w.contexts) c.songId: c.songTitle,
    };
    return DropdownButton<String?>(
      isExpanded: true,
      value: _songId,
      hint: const Text('Tất cả bài hát'),
      items: [
        const DropdownMenuItem(value: null, child: Text('Tất cả bài hát')),
        for (final song in titleById.entries)
          DropdownMenuItem(
            value: song.key,
            child: Text(song.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => _songId = v),
    );
  }
}

class _WordTile extends ConsumerWidget {
  const _WordTile({required this.word});

  final SavedWord word;

  Future<bool> _confirmDelete(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Xóa “${word.word}”?'),
          content: const Text('Từ sẽ bị xóa khỏi flashcard và lịch ôn tập.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xóa')),
          ],
        ),
      ) ??
      false;

  /// Mở bảng chi tiết của từ.
  void _openDetail(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _WordDetail(
        word: word,
        onDelete: () async {
          Navigator.pop(context);
          if (await _confirmDelete(context)) {
            await ref.read(vocabularyRepositoryProvider).delete(word.id);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Dismissible(
      // Vuốt sang trái để xóa, có hỏi lại.
      key: Key('word-${word.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: theme.colorScheme.errorContainer,
        child: const Icon(Icons.delete),
      ),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => ref.read(vocabularyRepositoryProvider).delete(word.id),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          title: _title(theme.textTheme),
          subtitle: Text(_subtitle(), maxLines: 3, overflow: TextOverflow.ellipsis),
          isThreeLine: true,
          trailing: IconButton(
            tooltip: 'Nghe phát âm',
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => ref.read(speechServiceProvider).speak(word.word),
          ),
          onTap: () => _openDetail(context, ref),
        ),
      ),
    );
  }

  Widget _title(TextTheme text) => Row(children: [
        Flexible(
          child: Text(word.word,
              style: const TextStyle(fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(width: 8),
        if (word.ipa.isNotEmpty)
          Flexible(
            child: Text(word.ipa,
                style: text.bodySmall, overflow: TextOverflow.ellipsis),
          ),
      ]);

  /// Ví dụ: "êm đềm, bình tĩnh" xuống dòng "Ôn lại: 27/12 · 2 câu hát".
  String _subtitle() {
    final schedule = word.sm2.isDue(DateTime.now())
        ? 'Cần ôn ngay'
        : 'Ôn lại: ${DateFormat('dd/MM').format(word.sm2.dueAt)}';
    return '${word.meaning}\n$schedule · ${word.contexts.length} câu hát';
  }
}

class _WordDetail extends ConsumerWidget {
  const _WordDetail({required this.word, required this.onDelete});

  final SavedWord word;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nghĩa và ví dụ
            Text(word.word, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text('${word.ipa}  ${word.pos}', style: text.bodyMedium),
            const SizedBox(height: 8),
            Text(word.meaning, style: text.titleMedium),
            if (word.example.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(word.example, style: const TextStyle(fontStyle: FontStyle.italic)),
              Text(word.exampleVi, style: text.bodySmall),
            ],
            const Divider(height: 24),

            // Lịch ôn
            Text('Lịch ôn SM-2: EF ${word.sm2.easeFactor.toStringAsFixed(2)} · '
                'khoảng cách ${word.sm2.intervalDays} ngày · đã ôn ${word.reviewCount} lần'),
            const SizedBox(height: 12),

            // Các câu hát đã lưu từ này
            Text('Câu hát chứa từ', style: text.labelLarge),
            for (final c in word.contexts) _lyricTile(ref, c),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Xóa từ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lyricTile(WidgetRef ref, WordContext c) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(c.line),
        subtitle: Text('${c.songTitle}${c.lineVi.isNotEmpty ? '\n${c.lineVi}' : ''}'),
        trailing: IconButton(
          tooltip: 'Phát đoạn nhạc chứa từ',
          icon: const Icon(Icons.play_circle_outline),
          onPressed: () => playWordContext(ref, c),
        ),
      );
}
