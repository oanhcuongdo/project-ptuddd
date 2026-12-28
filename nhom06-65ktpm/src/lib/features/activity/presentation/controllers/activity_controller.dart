import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/activity_session.dart';
import '../../domain/logic/activity_session_tracker.dart';
import '../../domain/repositories/activity_repository.dart';

class ActivityController extends ChangeNotifier {
  ActivityController({required this.repository, required this.ownerUid});

  final ActivityRepository repository;
  final String ownerUid;
  final ActivitySessionTracker tracker = ActivitySessionTracker();
  final List<ActivitySession> sessions = [];

  String activityName = 'Chạy bộ';
  String feeling = '';
  bool routeSaved = false;
  bool isLoading = false;
  String? errorMessage;
  String gpsStatus = 'Chưa bắt đầu';
  bool _disposed = false;
  String? _gpsSessionId;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> loadSessions() async {
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      sessions
        ..clear()
        ..addAll(await repository.getSessions(ownerUid: ownerUid));
    } catch (_) {
      errorMessage = 'Chưa tải được nhật ký vận động. Hãy thử lại.';
    } finally {
      isLoading = false;
      _notify();
    }
  }

  void setActivityName(String value) {
    activityName = value;
    _notify();
  }

  void setFeeling(String value) {
    feeling = value;
  }

  void setRouteSaved(bool value) {
    routeSaved = value;
    _notify();
  }

  void setGpsStatus(String value) {
    gpsStatus = value;
    _notify();
  }

  void startGps(DateTime now) {
    routeSaved = false;
    _gpsSessionId = const Uuid().v4();
    tracker.start(now);
    gpsStatus = 'Đang ghi buổi tập';
    errorMessage = null;
    _notify();
  }

  void pauseGps(DateTime now) {
    tracker.pause(now);
    gpsStatus = 'Đã tạm dừng';
    _notify();
  }

  void resumeGps(DateTime now) {
    tracker.resume(now);
    gpsStatus = 'Đang ghi buổi tập';
    _notify();
  }

  void addGpsPoint(GpsPoint point) {
    final accepted = tracker.addPoint(point);
    if (accepted == null) return;
    _notify();
  }

  void stopGps(DateTime now) {
    tracker.stop(now);
    gpsStatus = 'Đã dừng ghi';
    _notify();
  }

  void resetGps() {
    _gpsSessionId = null;
    tracker.status = ActivityStatus.idle;
    tracker.startedAt = null;
    tracker.pausedAt = null;
    tracker.stoppedAt = null;
    tracker.pausedDuration = Duration.zero;
    tracker.route.clear();
    tracker.estimatedDistanceMeters = 0;
    routeSaved = false;
    gpsStatus = 'Chưa bắt đầu';
    errorMessage = null;
    _notify();
  }

  Future<void> saveGpsSession(DateTime endedAt) async {
    final startedAt = tracker.startedAt;
    final sessionId = _gpsSessionId;
    if (startedAt == null || sessionId == null) return;
    final effectiveEndedAt = tracker.stoppedAt ?? endedAt;
    final duration = tracker.durationAt(effectiveEndedAt);
    final saveRoute = routeSaved && tracker.route.isNotEmpty;
    final session = ActivitySession(
      id: sessionId,
      ownerUid: ownerUid,
      activityName: activityName,
      durationSeconds: duration.inSeconds,
      estimatedDistanceMeters: tracker.estimatedDistanceMeters,
      feeling: feeling,
      routeSaved: saveRoute,
      startedAt: startedAt,
      endedAt: effectiveEndedAt,
      route: saveRoute ? List<GpsPoint>.from(tracker.route) : const [],
      inputSource: ActivityInputSource.gps,
    );
    final saved = await _save(session);
    if (saved && !_disposed) {
      resetGps();
    }
  }

  Future<void> saveManualSession({
    required int durationMinutes,
    required DateTime date,
  }) async {
    final endedAt = date;
    final startedAt = endedAt.subtract(Duration(minutes: durationMinutes));
    final session = ActivitySession(
      id: const Uuid().v4(),
      ownerUid: ownerUid,
      activityName: activityName,
      durationSeconds: durationMinutes * 60,
      estimatedDistanceMeters: 0,
      feeling: feeling,
      routeSaved: false,
      startedAt: startedAt,
      endedAt: endedAt,
      route: const [],
      inputSource: ActivityInputSource.manual,
    );
    await _save(session);
  }

  Future<bool> _save(ActivitySession session) async {
    if (isLoading || _disposed) return false;
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      await repository.saveSession(session);
      sessions.removeWhere((item) => item.id == session.id);
      sessions.insert(0, session);
      return true;
    } catch (_) {
      errorMessage = 'Chưa lưu được buổi tập. Hãy thử lại.';
      return false;
    } finally {
      isLoading = false;
      _notify();
    }
  }
}
