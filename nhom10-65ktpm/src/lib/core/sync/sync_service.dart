import 'dart:async';

import 'package:uuid/uuid.dart';

import '../storage/local_store.dart';

// ĐỒNG BỘ OFFLINE-FIRST: GỬI VÀ TẢI DỮ LIỆU
//
//   enqueue()  ghi thao tác vào hàng đợi `pending_ops` trong Hive
//   flush()    gửi hàng đợi lên cloud, máy chủ xác nhận xong mới xóa
//   pull()     tải phần mới từ cloud về rồi gộp vào Hive
//
// File này lo "gửi và tải thế nào". Thứ tự gửi trước, tải sau nằm ở
// account_sync.dart. Cách gộp hai bản của một thẻ nằm ở saved_word.dart.
//
// Nên đọc theo thứ tự: enqueue → _flushOnce → pull.

/// Hàm gộp bản đang lưu với bản mới đến. Gộp lại nhiều lần phải ra cùng kết quả.
typedef DocMerge = Map<String, dynamic> Function(
  Map<String, dynamic> current,
  Map<String, dynamic> incoming,
);

/// Những gì cần ở nơi lưu trữ trên mạng.
/// App dùng Firestore (`FirestoreRemoteStore`), test dùng bản giả trong bộ nhớ.
abstract class RemoteStore {
  /// Trường ghi giờ MÁY CHỦ nhận tài liệu. [SyncService.pull] dựa vào giờ này
  /// thay vì giờ của máy, nên không bỏ sót dữ liệu máy khác gửi muộn.
  static const syncedAtField = 'syncedAt';

  /// Ghi [data] vào [path], ví dụ `users/u1/words/star`, và đóng dấu
  /// [syncedAtField]. Nếu có [merge] thì gộp với bản đang có trên máy chủ
  /// trong một bước không thể chen ngang, thay vì ghi đè.
  Future<void> upsert(
    String path,
    Map<String, dynamic> data, {
    DocMerge? merge,
  });

  /// Lấy các tài liệu máy chủ nhận từ [syncedSinceMs] trở đi (tính cả đúng
  /// mốc đó); null thì lấy tất cả.
  Future<RemoteFetch> fetchChangedSince(
    String collectionPath,
    int? syncedSinceMs,
  );
}

/// Kết quả của [RemoteStore.fetchChangedSince].
class RemoteFetch {
  const RemoteFetch(this.docs, {required this.fromServer});

  final List<Map<String, dynamic>> docs;

  /// false nếu dữ liệu đến từ bộ nhớ đệm offline, tức là có thể đã cũ.
  final bool fromServer;
}

/// Báo lỗi khi tải về mà dữ liệu không đến từ máy chủ.
class StaleRemoteReadException implements Exception {
  const StaleRemoteReadException(this.collectionPath);

  final String collectionPath;

  @override
  String toString() =>
      'StaleRemoteReadException: $collectionPath was not read from the server';
}

/// Một hàng đợi dùng chung cho mọi tài khoản trên máy, nhưng chỉ gửi thao tác
/// của tài khoản đang đăng nhập.
class SyncService {
  SyncService(
    this._store,
    this._remote, {
    String? Function()? account,
    this.writeTimeout = const Duration(seconds: 10),
    this._mergers = const {},
  }) : _session = account;

  static const pendingBox = 'pending_ops';
  static const _metaBox = 'sync_meta';

  final LocalStore _store;

  /// null khi chạy chế độ local (không có Firebase).
  final RemoteStore? _remote;

  final _uuid = const Uuid();

  /// Hỏi uid đang đăng nhập ngay lúc gọi; null nếu là khách hoặc đã đăng xuất.
  /// Nếu không truyền hàm này (dùng trong test) thì gửi của mọi tài khoản.
  final String? Function()? _session;

  /// Thời gian chờ tối đa cho một lần gửi. Khi offline, lệnh ghi thường của
  /// Firestore không trả lời, nên thiếu giới hạn này thì hàng đợi bị treo.
  /// (Lệnh ghi có gộp dùng transaction, offline thì báo lỗi ngay.)
  final Duration writeTimeout;

  /// Cách gộp theo tên collection, ví dụ `words` → SavedWord.mergeJson.
  /// Collection không có trong đây: khi gửi thì ghi đè bản trên cloud, khi tải
  /// về thì bản có `updatedAt` mới hơn thắng.
  final Map<String, DocMerge> _mergers;

  /// Lượt gửi đang chạy, và lượt kế tiếp đang chờ (xem [flush]).
  Future<int>? _running;
  Future<int>? _next;
  String? _nextUid;

  /// Khóa của các thao tác đã gửi nhưng quá giờ, chưa rõ kết quả.
  final _unanswered = <String>{};

  bool get isEnabled => _remote != null;

  /// uid của tài khoản đang đăng nhập.
  String? get account => _session?.call();

  // ====================================================== 1. XẾP HÀNG ĐỢI

  /// Xếp một thao tác ghi vào hàng đợi. Chế độ local thì bỏ qua.
  Future<void> enqueue(String path, Map<String, dynamic> data) async {
    if (_remote == null) return;

    // Khóa bắt đầu bằng thời gian tạo, nên sắp theo khóa là đúng thứ tự ghi.
    final createdAt = DateTime.now().microsecondsSinceEpoch;
    final key = '${createdAt.toString().padLeft(20, '0')}_${_uuid.v4()}';

    final author = account;
    await _store.put(pendingBox, key, {
      'path': path,
      'data': data,
      // Đường dẫn chung như songs/... không chứa uid, nên phải ghi ai đã sửa.
      if (author != null && ownerOf(path) == null) 'by': author,
    });
  }

  // ================================================ 2. THAO TÁC CỦA AI?

  /// `users/{uid}/...` → uid. Đường dẫn chung như `songs/...` → null.
  static String? ownerOf(String path) {
    final parts = path.split('/');
    return parts.length >= 2 && parts.first == 'users' ? parts[1] : null;
  }

  /// Lượt gửi này được phép gửi cho ai?
  /// `send: false` là không gửi gì: đã đăng xuất, hoặc [uid] không phải tài
  /// khoản đang đăng nhập.
  ({bool send, String? uid}) _target(String? uid) {
    final session = _session;
    if (session == null) return (send: true, uid: uid);

    final current = session();
    final signedOut = current == null;
    final otherAccount = uid != null && uid != current;
    if (signedOut || otherAccount) return (send: false, uid: uid);
    return (send: true, uid: current);
  }

  /// Thao tác [op] có được gửi dưới tài khoản [uid] không?
  static bool _sendableBy(Map<String, dynamic> op, String? uid) {
    if (uid == null) return true;
    final owner = ownerOf(op['path'] as String) ?? op['by'] as String?;
    return owner == null || owner == uid;
  }

  /// Số thao tác đang chờ gửi của tài khoản đang đăng nhập.
  Future<int> pendingCount({String? uid}) async {
    if (_remote == null) return 0;
    final target = _target(uid);
    if (!target.send) return 0;
    return (await _store.entries(pendingBox)).values
        .where((op) => _sendableBy(op, target.uid))
        .length;
  }

  // ======================================================= 3. GỬI LÊN CLOUD

  /// Gửi hàng đợi, trả về số thao tác đã gửi xong.
  ///
  /// Mỗi lúc chỉ có một lượt chạy. Gọi thêm khi đang chạy thì không bị bỏ qua:
  /// các lời gọi đó dùng chung MỘT lượt kế tiếp.
  Future<int> flush({String? uid}) {
    if (_remote == null) return Future.value(0);

    // Đã có lượt kế tiếp đang chờ → dùng chung lượt đó.
    final next = _next;
    if (next != null) {
      _nextUid = uid;
      return next;
    }

    // Không có lượt nào đang chạy → chạy ngay.
    final running = _running;
    if (running == null) return _start(uid);

    // Đang có lượt chạy → đặt một lượt kế tiếp, chạy khi lượt này xong.
    _nextUid = uid;
    return _next = running.then<void>((_) {}, onError: (Object _) {}).then((_) {
      _next = null;
      return _start(_nextUid);
    });
  }

  /// Bắt đầu một lượt và ghi nhớ nó trong [_running] tới khi xong.
  Future<int> _start(String? uid) {
    final run = _flushOnce(uid);
    _running = run;
    run.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_running, run)) _running = null;
    });
    return run;
  }

  /// Một lượt gửi: đi qua từng thao tác từ cũ đến mới.
  Future<int> _flushOnce(String? uid) async {
    final remote = _remote!;
    final target = _target(uid);
    if (!target.send) return 0;

    final ops = await _store.entries(pendingBox);
    // Tài liệu có thao tác bị giữ lại: các thao tác sau của nó cũng phải chờ,
    // để bản cũ không ghi đè bản mới.
    final held = <String>{};
    var pushed = 0;

    for (final key in ops.keys.toList()..sort()) {
      final op = ops[key]!;
      final path = op['path'] as String;

      // Bước 1: bỏ qua thao tác chưa được phép gửi, vẫn giữ trong hàng đợi.
      if (held.contains(path)) continue;
      if (!_sendableBy(op, target.uid)) {
        held.add(path);
        continue;
      }

      // Bước 2: thao tác này gửi từ trước mà chưa có trả lời → dừng để giữ thứ tự.
      if (_unanswered.contains(key)) break;
      // Đã được xác nhận muộn trong lúc lượt này chạy → không gửi lại.
      if (await _store.get(pendingBox, key) == null) continue;

      // Bước 3: người dùng vừa đăng xuất hoặc đổi tài khoản → dừng.
      final current = _target(uid);
      if (!current.send || current.uid != target.uid) break;

      // Bước 4: gửi và chờ máy chủ xác nhận.
      final write = remote.upsert(
        path,
        Map<String, dynamic>.from(op['data'] as Map),
        merge: _mergerFor(path, document: true),
      );
      try {
        await write.timeout(writeTimeout);
      } on TimeoutException {
        _awaitLate(key, write);
        break;
      } catch (_) {
        // Lỗi ở dữ liệu chung chỉ giữ lại tài liệu đó; lỗi ở dữ liệu riêng
        // thì dừng cả lượt. Thao tác vẫn còn trong hàng đợi.
        if (ownerOf(path) == null) {
          held.add(path);
          continue;
        }
        break;
      }

      // Bước 5: đã xác nhận → lúc này mới xóa khỏi hàng đợi.
      await _store.delete(pendingBox, key);
      pushed++;
    }
    return pushed;
  }

  /// Tiếp tục nghe một lần gửi đã quá giờ.
  /// * Xác nhận muộn → xóa khỏi hàng đợi rồi gửi tiếp phần còn lại.
  /// * Thất bại → giữ lại chờ lần sau, không tự gửi lại để tránh lặp vô hạn.
  void _awaitLate(String key, Future<void> write) {
    _unanswered.add(key);
    write
        .then<void>(
          (_) async {
            try {
              await _store.delete(pendingBox, key);
            } finally {
              _unanswered.remove(key);
            }
            await flush();
          },
          onError: (Object _) => _unanswered.remove(key),
        )
        // Chạy nền, không ai chờ kết quả; nếu lỗi thì thao tác vẫn nằm trong
        // hàng đợi cho lần sau.
        .ignore();
  }

  // ================================================== 4. TẢI VỀ VÀ GỘP

  /// Tải phần mới của [collectionPath] về [localBox].
  /// Trả về số tài liệu trên máy đã thay đổi.
  Future<int> pull(String collectionPath, String localBox) async {
    final remote = _remote;
    if (remote == null) return 0;

    // Bước 1: đọc mốc lần tải trước (giờ máy chủ). Lần đầu chưa có thì tải hết.
    final metaKey = 'pull:$collectionPath';
    final since = (await _store.get(_metaBox, metaKey))?['synced'] as int?;

    // Bước 2: lấy các tài liệu mới; không chấp nhận dữ liệu từ bộ nhớ đệm.
    final fetch = await remote.fetchChangedSince(collectionPath, since);
    if (!fetch.fromServer) throw StaleRemoteReadException(collectionPath);

    // Bước 3: gộp từng tài liệu vào Hive.
    final merge = _mergerFor(collectionPath, document: false) ?? resolve;
    var changed = 0;
    var cursor = since ?? 0;
    for (final fetched in fetch.docs) {
      final doc = Map<String, dynamic>.from(fetched);
      final syncedAt = (doc.remove(RemoteStore.syncedAtField) as num?)?.toInt();
      if (syncedAt != null && syncedAt > cursor) cursor = syncedAt;

      final id = doc['id'] as String;
      final local = await _store.get(localBox, id);
      final merged = local == null ? doc : merge(local, doc);
      if (local == null || !_sameData(merged, local)) {
        await _store.put(localBox, id, merged);
        changed++;
      }
    }

    // Bước 4: nhớ mốc mới cho lần tải sau.
    await _store.put(_metaBox, metaKey, {'synced': cursor});
    return changed;
  }

  /// Cách gộp mặc định: bản có `updatedAt` mới hơn thắng, bằng nhau thì giữ
  /// bản trên máy.
  static Map<String, dynamic> resolve(
    Map<String, dynamic>? local,
    Map<String, dynamic> remote,
  ) {
    if (local == null) return remote;
    final localTime = (local['updatedAt'] as num?)?.toInt() ?? 0;
    final remoteTime = (remote['updatedAt'] as num?)?.toInt() ?? 0;
    return remoteTime > localTime ? remote : local;
  }

  /// Tìm cách gộp riêng của collection chứa [path], null nếu không có.
  /// Đường dẫn tài liệu `users/u1/words/star` → collection là phần áp chót;
  /// đường dẫn collection `users/u1/words` → phần cuối.
  DocMerge? _mergerFor(String path, {required bool document}) {
    final parts = path.split('/');
    final index = parts.length - (document ? 2 : 1);
    return index < 0 ? null : _mergers[parts[index]];
  }

  /// So sánh sâu hai giá trị dạng JSON, để không ghi lại khi không có gì đổi.
  static bool _sameData(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _sameData(a[k], b[k]));
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_sameData(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }
}
