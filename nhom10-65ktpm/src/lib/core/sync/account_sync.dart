import 'dart:async';

import 'sync_service.dart';

// QUY TRÌNH ĐỒNG BỘ CHO TÀI KHOẢN ĐANG ĐĂNG NHẬP
//
//   1. gửi thay đổi đang chờ            _send()
//   2. tải dữ liệu mới về               _downloadThenPublish()
//   3. cập nhật hồ sơ công khai (XP)    _downloadThenPublish()
//
// Bước 3 chỉ chạy khi bước 2 thành công. Nếu không, máy mới cài (XP = 0) sẽ
// ghi đè XP cũ trên cloud.
//
// Có mạng lại, mở lại app, đưa app xuống nền, đăng nhập, kéo làm mới và nút
// "Đồng bộ ngay" đều gọi chung syncNow(). Riêng lúc đăng xuất chỉ gửi
// (SyncService.flush), không tải.

/// Kết quả một lần đồng bộ.
class SyncOutcome {
  const SyncOutcome({
    required this.pushed,
    required this.remaining,
    this.sendFailed = false,
    this.pullFailed = false,
    this.signedIn = true,
  });

  final int pushed; // số thay đổi đã gửi xong
  final int remaining; // số thay đổi còn chờ
  final bool sendFailed; // gửi bị lỗi hoặc quá giờ
  final bool pullFailed; // tải bị lỗi hoặc quá giờ
  final bool signedIn; // false: khách hoặc đã đăng xuất

  /// Đã gửi hết và đã tải được dữ liệu mới nhất.
  bool get complete => signedIn && remaining == 0 && !sendFailed && !pullFailed;

  /// Câu thông báo cho người học. Không báo thành công khi còn việc dang dở.
  String get message {
    if (!signedIn) return 'Đăng nhập tài khoản để đồng bộ dữ liệu';
    if (remaining > 0 || sendFailed) {
      final sent = pushed > 0 ? 'Đã gửi $pushed thay đổi; ' : '';
      final left = remaining > 0
          ? 'còn $remaining thay đổi chưa đồng bộ'
          : 'chưa gửi được lên máy chủ';
      return '$sent$left. Kiểm tra kết nối rồi thử lại.';
    }
    if (pullFailed) {
      return 'Đã gửi hết thay đổi nhưng chưa tải được dữ liệu mới. '
          'Kiểm tra kết nối rồi thử lại.';
    }
    return pushed > 0
        ? 'Đã đồng bộ $pushed thay đổi'
        : 'Dữ liệu đã được đồng bộ';
  }
}

class AccountSync {
  AccountSync({
    required this._sync,
    required this._account,
    required this._pull,
    required void Function(String uid) publishProfile,
    this.sendLimit = const Duration(seconds: 20),
    this.pullLimit = const Duration(seconds: 20),
  }) : _publish = publishProfile;

  final SyncService _sync;

  /// Hỏi uid đang đăng nhập; null nếu là khách hoặc đã đăng xuất.
  final String? Function() _account;

  /// Tải từ, tiến độ bài hát, XP của tài khoản và danh sách bài hát.
  /// Phải báo lỗi nếu không tải được từ máy chủ.
  final Future<void> Function(String uid) _pull;

  /// Cập nhật hồ sơ công khai, không chờ kết quả.
  final void Function(String uid) _publish;

  /// Giới hạn thời gian, để không chờ mãi khi mất mạng.
  final Duration sendLimit;
  final Duration pullLimit;

  /// Các tài khoản đã tải dữ liệu thành công trong lần mở app này.
  final _reconciled = <String>{};

  /// Lượt đang chạy và lượt kế tiếp, cùng cách làm với SyncService.flush.
  Future<SyncOutcome>? _running;
  Future<SyncOutcome>? _next;

  bool get isEnabled => _sync.isEnabled;

  /// Đã được phép công bố XP của [uid] chưa? Chế độ local thì luôn được.
  bool isReconciled(String uid) => !isEnabled || _reconciled.contains(uid);

  /// Số thay đổi đang chờ gửi, hiện ở màn Cài đặt.
  Future<int> pending() async {
    final uid = _account();
    if (!isEnabled || uid == null) return 0;
    return _sync.pendingCount(uid: uid);
  }

  /// Đồng bộ ngay. Nếu đang có một lượt chạy thì xếp một lượt kế tiếp, các lời
  /// gọi trong lúc chờ dùng chung lượt đó.
  Future<SyncOutcome> syncNow() {
    final next = _next;
    if (next != null) return next;

    final running = _running;
    if (running == null) return _start();

    return _next = running.then<void>((_) {}, onError: (Object _) {}).then((_) {
      _next = null;
      return _start();
    });
  }

  /// Bắt đầu một lượt và ghi nhớ nó trong [_running] tới khi xong.
  Future<SyncOutcome> _start() {
    final run = _run();
    _running = run;
    run.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_running, run)) _running = null;
    });
    return run;
  }

  /// Một lượt đồng bộ đầy đủ.
  Future<SyncOutcome> _run() async {
    final uid = _account();

    // Khách hoặc đã đăng xuất: không gửi, không tải.
    if (uid == null) {
      return const SyncOutcome(pushed: 0, remaining: 0, signedIn: false);
    }
    // Chế độ local: dữ liệu trên máy là bản duy nhất, chỉ cập nhật hồ sơ.
    if (!isEnabled) {
      _publish(uid);
      return const SyncOutcome(pushed: 0, remaining: 0);
    }

    final sent = await _send(uid);
    final downloaded = await _downloadThenPublish(uid);
    final waiting = await _countWaiting(uid);

    return SyncOutcome(
      pushed: sent ?? 0,
      remaining: waiting ?? 0,
      sendFailed: sent == null || waiting == null,
      pullFailed: !downloaded,
    );
  }

  /// Bước 1: gửi hàng đợi. Trả về số đã gửi, hoặc null nếu lỗi/quá giờ
  /// (thao tác chưa gửi vẫn nằm trong hàng đợi).
  Future<int?> _send(String uid) async {
    try {
      return await _sync.flush(uid: uid).timeout(sendLimit);
    } catch (_) {
      return null;
    }
  }

  /// Bước 2 và 3: tải dữ liệu, thành công thì mới công bố hồ sơ.
  /// Kiểm tra tài khoản cả trước và sau khi tải, vì người dùng có thể vừa đổi
  /// tài khoản; khi đó lượt kế tiếp sẽ lo cho tài khoản mới.
  Future<bool> _downloadThenPublish(String uid) async {
    if (_account() != uid) return false;
    try {
      await _pull(uid).timeout(pullLimit);
      if (_account() != uid) return false;
      _reconciled.add(uid);
      _publish(uid);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Đếm số thay đổi còn chờ, null nếu không đếm được.
  Future<int?> _countWaiting(String uid) async {
    try {
      return await _sync.pendingCount(uid: uid);
    } catch (_) {
      return null;
    }
  }
}
