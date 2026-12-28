import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/widgets.dart';
import '../../player/presentation/player_controller.dart';
import '../../songs/data/song_repository.dart';
import '../../songs/domain/lrc_parser.dart';
import '../../songs/domain/song.dart';
import '../domain/song_editor_logic.dart';

// MÀN "KIỂM TRA LỜI ĐỒNG BỘ"
// Phát thử bài chưa lưu. Khi nhạc tới đầu một câu, admin bấm "Gán mốc" để đặt
// lại thời gian câu đó. Đóng màn thì trả lời đã sửa về form bằng
// SyncPreviewResult; màn này không tự lưu gì.

class SyncPreviewResult {
  const SyncPreviewResult(this.lrcText, this.duration);

  /// Lời LRC sau khi căn lại.
  final String lrcText;

  /// Độ dài bài do trình phát báo về, bằng 0 nếu không biết.
  final Duration duration;
}

class LyricsSyncPreviewScreen extends ConsumerStatefulWidget {
  const LyricsSyncPreviewScreen({super.key, required this.song});

  /// Bài tạm tạo từ form, chưa lưu.
  final Song song;

  @override
  ConsumerState<LyricsSyncPreviewScreen> createState() => _LyricsSyncPreviewScreenState();
}

class _LyricsSyncPreviewScreenState extends ConsumerState<LyricsSyncPreviewScreen> {
  late String _lrc = widget.song.lrcText ?? ''; // văn bản LRC đang sửa
  late SongLyrics _lyrics; // các câu đọc được từ _lrc
  int _selected = 0; // câu sẽ được gán mốc
  bool _changed = false;
  late final PlayerController _player;

  @override
  void initState() {
    super.initState();
    _rebuildLyrics();
    _player = ref.read(playerControllerProvider.notifier);

    // Mỗi lần mở dùng một id mới, vì trình phát bỏ qua bài đang mở sẵn và kho
    // bài hát lưu tạm lời theo id.
    final now = DateTime.now().millisecondsSinceEpoch;
    final temp = Song.fromJson({
      ...widget.song.toJson(),
      'id': '${widget.song.id}__preview_$now',
      'updatedAt': now,
    });
    Future.microtask(() => _player.open(temp, autoplay: true));
  }

  void _rebuildLyrics() {
    _lyrics = SongRepository.buildLyrics(
      widget.song.copyWith(lrcText: _lrc),
      LrcParser.parse(_lrc),
    );
  }

  // ------------------------------------------------------ Xử lý thao tác

  /// Bấm "Gán mốc": đặt câu đang chọn tại [position] rồi chọn câu kế tiếp.
  void _mark(Duration position) {
    if (_lyrics.lines.isEmpty) return;
    setState(() {
      _lrc = retimeLine(_lrc, _selected, position);
      _rebuildLyrics();
      _changed = true;
      if (_selected < _lyrics.lines.length - 1) _selected++;
    });
  }

  /// Chạm một câu: chọn câu đó và tua nhạc tới đầu câu.
  void _select(int index) {
    setState(() => _selected = index);
    _player.seek(_lyrics.lines[index].start);
  }

  /// Dừng nhạc, đóng màn và trả kết quả về form.
  void _finish() {
    final duration = ref.read(playerControllerProvider).duration;
    _player.pause();
    Navigator.of(context).pop(SyncPreviewResult(_lrc, duration));
  }

  // ----------------------------------------------------------- Giao diện

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerControllerProvider);
    return PopScope(
      // Bấm nút Back cũng phải đi qua _finish để không mất phần đã căn.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kiểm tra lời đồng bộ'),
          actions: [TextButton(onPressed: _finish, child: const Text('Xong'))],
        ),
        body: Column(
          children: [
            if (player.error != null) _errorBanner(player.error!),
            if (player.loading) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Đánh dấu thời gian: chạm một câu để chọn và tua tới câu đó. Khi nhạc đến đầu câu đã chọn, '
                'nhấn "Gán mốc" để đặt lại thời gian (tự chuyển sang câu tiếp theo).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(child: _lineList(player.position)),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: _controls(player),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBanner(String error) => MaterialBanner(
    content: Text(error),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(SyncPreviewResult(_lrc, Duration.zero)),
        child: const Text('Đóng'),
      ),
    ],
  );

  /// Danh sách câu: chữ đậm là câu đang hát, nền màu là câu đang chọn.
  Widget _lineList(Duration position) {
    final theme = Theme.of(context);
    final lines = _lyrics.lines;
    if (lines.isEmpty) {
      return const EmptyState(icon: Icons.lyrics_outlined, title: 'Chưa có dòng lời nào');
    }
    final playing = LrcParser.activeIndex(_lyrics.starts, position);
    return ListView.builder(
      itemCount: lines.length,
      itemBuilder: (context, i) {
        final line = lines[i];
        return ListTile(
          key: ValueKey('preview_line_$i'),
          selected: i == _selected,
          selectedTileColor: theme.colorScheme.secondaryContainer,
          leading: Text(
            LrcParser.format(line.start),
            style: theme.textTheme.labelSmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          title: Text(
            line.en,
            style: TextStyle(
              fontWeight: i == playing ? FontWeight.w700 : FontWeight.normal,
              color: i == playing ? theme.colorScheme.primary : null,
            ),
          ),
          subtitle: line.vi.isEmpty ? null : Text(line.vi),
          onTap: () => _select(i),
        );
      },
    );
  }

  /// Phát/dừng, thời gian và nút "Gán mốc".
  Widget _controls(PlayerState player) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: player.playing ? 'Tạm dừng' : 'Phát',
          onPressed: player.loading ? null : _player.togglePlay,
          icon: Icon(player.playing ? Icons.pause : Icons.play_arrow),
        ),
        const SizedBox(width: 8),
        // Xếp dọc và cho co giãn, để không tràn ngang trên màn hình hẹp.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${formatDuration(player.position)} / ${formatDuration(player.duration)}',
                style: theme.textTheme.bodyMedium,
              ),
              if (_changed)
                Text('Đã sửa', style: TextStyle(color: theme.colorScheme.tertiary)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          key: const ValueKey('mark_time'),
          onPressed: _lyrics.lines.isEmpty ? null : () => _mark(player.position),
          icon: const Icon(Icons.timer_outlined),
          label: Text('Gán mốc câu ${_selected + 1}'),
        ),
      ],
    );
  }
}
