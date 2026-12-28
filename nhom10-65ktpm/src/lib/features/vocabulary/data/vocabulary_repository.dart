import '../../../core/events/app_event_bus.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/text/text_utils.dart';
import '../domain/saved_word.dart';
import '../domain/sm2.dart';

// KHO TỪ VỰNG - trung tâm của phần từ vựng.
// Màn hình chỉ gọi các hàm ở đây, không tự đọc/ghi dữ liệu.
//
//   save()   lưu từ      ┐
//   review() ôn thẻ      ├─> _write() ─> Hive ─> hàng đợi ─> Firestore
//   delete() xóa mềm     ┘
//
// Riêng save() và review() còn phát sự kiện để phần tiến độ (M4) tính XP.

/// Kết quả lưu từ, để màn hình hiện đúng thông báo.
enum SaveWordOutcome {
  /// Từ mới, đã tạo thẻ.
  created,

  /// Đã có thẻ, chỉ thêm câu hát mới.
  contextAdded,

  /// Đã có cả từ lẫn câu hát này, không thay đổi gì.
  alreadySaved,

  /// Thẻ từng bị xóa, nay tạo lại với lịch ôn mới.
  restored,
}

/// Bộ thẻ của một người dùng.
/// Trên máy: box Hive `words_{uid}`. Trên cloud: `users/{uid}/words/{id}`.
class VocabularyRepository {
  VocabularyRepository({
    required this._store,
    required this._sync,
    required this._bus,
    required this.uid,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final LocalStore _store; // đọc/ghi Hive
  final SyncService _sync; // hàng đợi gửi lên cloud
  final AppEventBus _bus; // báo cho phần tiến độ
  final DateTime Function() _now; // test truyền giờ giả vào đây
  final String uid;

  /// Mỗi người dùng một box riêng nên dữ liệu không lẫn nhau.
  String get _box => 'words_$uid';

  /// Khách chỉ học trên máy, không đồng bộ.
  bool get _syncs => !uid.startsWith('guest');

  // ---------------------------------------------------------------- Đọc

  /// Báo mỗi khi bộ thẻ thay đổi, để màn hình tự cập nhật.
  Stream<void> watch() => _store.watch(_box);

  /// Các thẻ chưa xóa, mới nhất đứng trước.
  Future<List<SavedWord>> words() async {
    final all = [
      for (final json in await _store.values(_box)) SavedWord.fromJson(json),
    ];
    return all.where((w) => !w.isDeleted).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Các thẻ đến hạn ôn, thẻ quá hạn lâu nhất đứng trước.
  Future<List<SavedWord>> due() async {
    final now = _now();
    return (await words()).where((w) => w.sm2.isDue(now)).toList()
      ..sort((a, b) => a.sm2.dueAt.compareTo(b.sm2.dueAt));
  }

  /// Tìm thẻ theo từ gốc, kể cả thẻ đã xóa mềm.
  Future<SavedWord?> byId(String id) async {
    final json = await _store.get(_box, normalizeWord(id));
    return json == null ? null : SavedWord.fromJson(json);
  }

  Future<bool> isSaved(String lemma) async {
    final w = await byId(lemma);
    return w != null && !w.isDeleted;
  }

  // ---------------------------------------------------------------- Ghi

  /// Mọi thay đổi đều đi qua đây: ghi máy trước, xếp hàng gửi cloud sau.
  Future<void> _write(SavedWord w) async {
    await _store.put(_box, w.id, w.toJson());
    if (_syncs) await _sync.enqueue('users/$uid/words/${w.id}', w.toJson());
  }

  /// Lưu từ [lemma] kèm câu hát [context]. Mỗi từ gốc chỉ có một thẻ.
  Future<SaveWordOutcome> save({
    required String lemma,
    required String ipa,
    required String pos,
    required String meaning,
    String example = '',
    String exampleVi = '',
    WordContext? context,
  }) async {
    final id = normalizeWord(lemma);
    final nowMs = _now().millisecondsSinceEpoch;
    final existing = await byId(id);

    final SavedWord card;
    final SaveWordOutcome outcome;
    if (existing == null || existing.isDeleted) {
      // Trường hợp 1: chưa có thẻ, hoặc thẻ đã xóa → tạo mới, đến hạn ôn ngay.
      card = SavedWord(
        id: id,
        word: id,
        ipa: ipa,
        pos: pos,
        meaning: meaning,
        example: example,
        exampleVi: exampleVi,
        contexts: [?context],
        sm2: Sm2State(dueAt: _now()),
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      outcome =
          existing == null ? SaveWordOutcome.created : SaveWordOutcome.restored;
    } else if (context == null ||
        existing.contexts.any((c) => c.key == context.key)) {
      // Trường hợp 2: đã có thẻ, không có câu hát nào mới → không làm gì.
      return SaveWordOutcome.alreadySaved;
    } else {
      // Trường hợp 3: đã có thẻ, câu hát mới → thêm câu, giữ nguyên lịch ôn.
      card = existing.copyWith(
        contexts: [...existing.contexts, context],
        updatedAt: nowMs,
      );
      outcome = SaveWordOutcome.contextAdded;
    }

    await _write(card);
    _bus.emit(LearningEvent(
      // Mã cố định theo từ, nên mỗi từ chỉ được cộng XP một lần.
      id: 'word:$id',
      type: LearningEventType.wordSaved,
      uid: uid,
      data: {'lemma': id, 'songId': context?.songId},
    ));
    return outcome;
  }

  /// Ghi nhận một lần ôn và tính lại lịch bằng SM-2.
  Future<SavedWord> review(String id, ReviewGrade grade) async {
    final card = await byId(id);
    if (card == null) throw StateError('Word $id not found');

    final now = _now();
    final reviewed = card.copyWith(
      sm2: Sm2.review(card.sm2, grade.quality, now),
      reviewCount: card.reviewCount + 1,
      lapses: grade.isCorrect ? card.lapses : card.lapses + 1,
      updatedAt: now.millisecondsSinceEpoch,
    );
    await _write(reviewed);

    _bus.emit(LearningEvent(
      // Mã có ngày, nên mỗi từ chỉ được cộng XP ôn đúng một lần mỗi ngày.
      id: 'review:$id:${dayKey(now)}:${grade.isCorrect ? 'ok' : 'miss'}',
      type: LearningEventType.flashcardReviewed,
      uid: uid,
      data: {'lemma': id, 'quality': grade.quality},
      at: now,
    ));
    return reviewed;
  }

  /// Xóa mềm: chỉ đánh dấu [SavedWord.isDeleted] để việc xóa cũng đồng bộ.
  Future<void> delete(String id) async {
    final card = await byId(id);
    if (card == null) return;
    await _write(card.copyWith(
      isDeleted: true,
      updatedAt: _now().millisecondsSinceEpoch,
    ));
  }

  /// Tải thẻ mới từ cloud về máy.
  Future<void> pull() => _sync.pull('users/$uid/words', _box);
}
