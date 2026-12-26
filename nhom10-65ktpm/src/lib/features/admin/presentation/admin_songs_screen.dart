import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/router.dart';
import '../../../core/ui/widgets.dart';
import '../../songs/domain/song.dart';

// DANH SÁCH BÀI HÁT CHO ADMIN
// Hiện mọi bài, kể cả bài đang ẩn: tìm kiếm, ẩn/hiện, thêm và sửa.

class AdminSongsScreen extends ConsumerStatefulWidget {
  const AdminSongsScreen({super.key});

  @override
  ConsumerState<AdminSongsScreen> createState() => _AdminSongsScreenState();
}

class _AdminSongsScreenState extends ConsumerState<AdminSongsScreen> {
  String _query = '';
  final Set<String> _busy = {}; // id các bài đang lưu trạng thái ẩn/hiện

  bool _matches(Song s) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return s.title.toLowerCase().contains(q) ||
        s.artist.toLowerCase().contains(q) ||
        s.level.toLowerCase() == q ||
        s.keywords.any((k) => k.toLowerCase().contains(q));
  }

  /// Ẩn hoặc hiện bài: chỉ đổi cờ `hidden`, không xóa dữ liệu.
  Future<void> _toggleHidden(Song song) async {
    setState(() => _busy.add(song.id));
    try {
      await ref.read(songRepositoryProvider).save(song.copyWith(hidden: !song.hidden));
      showMessage(song.hidden ? 'Đã hiện "${song.title}"' : 'Đã ẩn "${song.title}"');
    } catch (e) {
      showMessage('Không cập nhật được: $e');
    } finally {
      if (mounted) setState(() => _busy.remove(song.id));
    }
  }

  // ----------------------------------------------------------- Giao diện

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(title: const Text('Quản lý bài hát'));

    // Chưa biết ai đang đăng nhập → chờ. Không phải admin → chặn.
    if (ref.watch(authStateProvider) is AsyncLoading) {
      return Scaffold(appBar: appBar, body: const LoadingView());
    }
    final user = ref.watch(currentUserProvider);
    if (user == null || !user.isAdmin) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(
          icon: Icons.lock_outline,
          title: 'Chỉ quản trị viên nội dung mới truy cập được',
        ),
      );
    }

    final songs = ref.watch(allSongsProvider);
    return Scaffold(
      appBar: appBar,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.editSong(null)),
        icon: const Icon(Icons.add),
        label: const Text('Thêm bài hát'),
      ),
      body: Column(
        children: [
          _searchField(),
          Expanded(
            child: songs.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(allSongsProvider)),
              data: _songList,
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: TextField(
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        hintText: 'Tìm theo tên, ca sĩ, từ khóa, trình độ',
      ),
      onChanged: (v) => setState(() => _query = v),
    ),
  );

  Widget _songList(List<Song> all) {
    final shown = all.where(_matches).toList();
    final hiddenCount = all.where((s) => s.hidden).length;
    if (shown.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off,
        title: 'Không có bài hát phù hợp',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: shown.length + 1, // thêm 1 vì dòng đầu là dòng thống kê
      itemBuilder: (context, i) {
        if (i > 0) return _songTile(shown[i - 1]);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            '${all.length} bài hát · $hiddenCount đang ẩn',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }

  Widget _songTile(Song s) => ListTile(
    key: ValueKey('admin_song_${s.id}'),
    leading: Opacity(
      opacity: s.hidden ? 0.4 : 1,
      child: SongCover(song: s, size: 48, radius: 8),
    ),
    title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Row(
      children: [
        LevelBadge(s.level),
        const SizedBox(width: 6),
        if (s.hidden) ...[_hiddenBadge(), const SizedBox(width: 6)],
        Expanded(
          child: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
    trailing: _busy.contains(s.id)
        ? const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : IconButton(
            key: ValueKey('toggle_hidden_${s.id}'),
            tooltip: s.hidden ? 'Hiện bài hát' : 'Ẩn bài hát',
            icon: Icon(s.hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => _toggleHidden(s),
          ),
    onTap: () => context.push(Routes.editSong(s.id)),
  );

  Widget _hiddenBadge() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Đang ẩn',
        style: TextStyle(fontSize: 12, color: colors.onErrorContainer),
      ),
    );
  }
}
