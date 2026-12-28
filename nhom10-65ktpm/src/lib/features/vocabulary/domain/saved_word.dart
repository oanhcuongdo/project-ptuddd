import 'sm2.dart';

// DỮ LIỆU CỦA MỘT FLASHCARD
// * WordContext: từ được gặp ở câu hát nào.
// * SavedWord: một thẻ = nghĩa + các câu hát + lịch ôn SM-2.
// * SavedWord.mergeJson: gộp hai bản của cùng một thẻ khi đồng bộ hai máy.

/// Câu hát mà người học đã chạm để lưu từ.
class WordContext {
  const WordContext({
    required this.songId,
    required this.songTitle,
    required this.lineIndex,
    required this.line,
    this.lineVi = '',
    required this.startMs,
    required this.endMs,
  });

  final String songId;
  final String songTitle;
  final int lineIndex;
  final String line;
  final String lineVi;

  /// Đoạn nhạc của câu này, dùng cho nút "Nghe đoạn nhạc".
  final int startMs;
  final int endMs;

  /// Hai ngữ cảnh trùng nhau khi cùng bài và cùng dòng.
  String get key => '$songId#$lineIndex';

  factory WordContext.fromJson(Map<String, dynamic> j) => WordContext(
        songId: j['songId'] as String,
        songTitle: j['songTitle'] as String? ?? '',
        lineIndex: (j['lineIndex'] as num).toInt(),
        line: j['line'] as String? ?? '',
        lineVi: j['lineVi'] as String? ?? '',
        startMs: (j['startMs'] as num?)?.toInt() ?? 0,
        endMs: (j['endMs'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'songId': songId,
        'songTitle': songTitle,
        'lineIndex': lineIndex,
        'line': line,
        'lineVi': lineVi,
        'startMs': startMs,
        'endMs': endMs,
      };
}

/// Một flashcard. Đối tượng không sửa trực tiếp được; muốn đổi thì tạo bản
/// sao bằng [copyWith].
class SavedWord {
  const SavedWord({
    required this.id,
    required this.word,
    required this.ipa,
    required this.pos,
    required this.meaning,
    this.example = '',
    this.exampleVi = '',
    this.contexts = const [],
    required this.sm2,
    this.reviewCount = 0,
    this.lapses = 0,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  /// Từ gốc đã chuẩn hóa. Vì id là từ gốc nên mỗi từ chỉ có một thẻ.
  final String id;

  final String word;
  final String ipa;
  final String pos;
  final String meaning;
  final String example;
  final String exampleVi;

  /// Các câu hát đã lưu từ này.
  final List<WordContext> contexts;

  /// Lịch ôn hiện tại.
  final Sm2State sm2;

  final int reviewCount; // tổng số lần ôn
  final int lapses; // số lần bấm Quên

  /// Thời gian theo đồng hồ của máy, tính bằng mili giây.
  final int createdAt;
  final int updatedAt;

  /// Xóa mềm: chỉ đánh dấu, để máy khác biết thẻ đã bị xóa khi đồng bộ.
  final bool isDeleted;

  Set<String> get songIds => {for (final c in contexts) c.songId};

  // ------------------------------------------------- Đổi qua lại với JSON

  factory SavedWord.fromJson(Map<String, dynamic> j) => SavedWord(
        id: j['id'] as String,
        word: j['word'] as String,
        ipa: j['ipa'] as String? ?? '',
        pos: j['pos'] as String? ?? '',
        meaning: j['meaning'] as String? ?? '',
        example: j['example'] as String? ?? '',
        exampleVi: j['exampleVi'] as String? ?? '',
        contexts: [
          for (final c in j['contexts'] as List? ?? const [])
            WordContext.fromJson(Map<String, dynamic>.from(c as Map)),
        ],
        sm2: Sm2State(
          easeFactor: (j['ef'] as num?)?.toDouble() ?? 2.5,
          intervalDays: (j['interval'] as num?)?.toInt() ?? 0,
          repetitions: (j['repetitions'] as num?)?.toInt() ?? 0,
          dueAt: DateTime.fromMillisecondsSinceEpoch(
            (j['dueAt'] as num?)?.toInt() ?? 0,
          ),
        ),
        reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
        lapses: (j['lapses'] as num?)?.toInt() ?? 0,
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
        isDeleted: j['isDeleted'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'ipa': ipa,
        'pos': pos,
        'meaning': meaning,
        'example': example,
        'exampleVi': exampleVi,
        'contexts': [for (final c in contexts) c.toJson()],
        'ef': sm2.easeFactor,
        'interval': sm2.intervalDays,
        'repetitions': sm2.repetitions,
        'dueAt': sm2.dueAt.millisecondsSinceEpoch,
        'reviewCount': reviewCount,
        'lapses': lapses,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  // --------------------------------------------- Gộp hai bản khi đồng bộ

  /// Gộp hai bản của cùng một thẻ từ hai máy, để không mất lịch sử ôn.
  ///
  /// Đổi chỗ hai bản vẫn chọn cùng một lịch ôn, và gộp lại lần nữa không đổi
  /// gì thêm. Nhờ vậy máy chủ và mọi máy đi tới cùng một thẻ.
  static Map<String, dynamic> mergeJson(
    Map<String, dynamic> current,
    Map<String, dynamic> incoming,
  ) {
    final a = SavedWord.fromJson(current);
    final b = SavedWord.fromJson(incoming);

    // Trường hợp 1: một bên đã xóa, bên kia chưa → bản sửa sau thắng trọn vẹn.
    if (a.isDeleted != b.isDeleted) {
      final later = _compareUpdated(a, b) >= 0 ? a : b;
      return later.toJson();
    }

    // Trường hợp 2: giữ lịch SM-2 của bản ôn nhiều hơn, thêm câu hát của bản kia.
    final aWins = _compareHistory(a, b) >= 0;
    final winner = aWins ? a : b;
    final other = aWins ? b : a;
    final createdFirst = winner.createdAt < other.createdAt;
    final updatedLast = winner.updatedAt > other.updatedAt;
    return winner
        .copyWith(
          contexts: _joinContexts(winner.contexts, other.contexts),
          createdAt: createdFirst ? winner.createdAt : other.createdAt,
          updatedAt: updatedLast ? winner.updatedAt : other.updatedAt,
        )
        .toJson();
  }

  /// Nối hai danh sách câu hát, bỏ câu trùng.
  static List<WordContext> _joinContexts(
    List<WordContext> first,
    List<WordContext> second,
  ) {
    final seen = {for (final c in first) c.key};
    return [
      ...first,
      for (final c in second)
        if (seen.add(c.key)) c, // add() trả về false nếu đã có
    ];
  }

  /// So số lần ôn; bằng nhau thì so thời gian sửa.
  /// Các hàm so sánh trả về số dương khi [a] thắng.
  static int _compareHistory(SavedWord a, SavedWord b) {
    final reviews = a.reviewCount.compareTo(b.reviewCount);
    return reviews != 0 ? reviews : _compareUpdated(a, b);
  }

  /// So thời gian sửa. Nếu trùng cả thời gian thì vẫn phải chọn cố định một
  /// bản để mọi máy chọn giống nhau: ưu tiên bản đã xóa, rồi so nội dung.
  static int _compareUpdated(SavedWord a, SavedWord b) {
    final time = a.updatedAt.compareTo(b.updatedAt);
    if (time != 0) return time;
    if (a.isDeleted != b.isDeleted) return a.isDeleted ? 1 : -1;

    // Bỏ contexts và createdAt vì hai trường này thay đổi sau khi gộp.
    String content(SavedWord w) =>
        (w.toJson()
              ..remove('contexts')
              ..remove('createdAt'))
            .toString();
    return content(a).compareTo(content(b));
  }

  SavedWord copyWith({
    List<WordContext>? contexts,
    Sm2State? sm2,
    int? reviewCount,
    int? lapses,
    int? updatedAt,
    bool? isDeleted,
    String? meaning,
    int? createdAt,
  }) =>
      SavedWord(
        id: id,
        word: word,
        ipa: ipa,
        pos: pos,
        meaning: meaning ?? this.meaning,
        example: example,
        exampleVi: exampleVi,
        contexts: contexts ?? this.contexts,
        sm2: sm2 ?? this.sm2,
        reviewCount: reviewCount ?? this.reviewCount,
        lapses: lapses ?? this.lapses,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        isDeleted: isDeleted ?? this.isDeleted,
      );
}
