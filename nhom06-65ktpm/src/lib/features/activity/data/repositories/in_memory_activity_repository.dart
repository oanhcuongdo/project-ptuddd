import '../../domain/entities/activity_session.dart';
import '../../domain/repositories/activity_repository.dart';

class InMemoryActivityRepository implements ActivityRepository {
  final Map<String, List<ActivitySession>> _sessions = {};

  @override
  Future<void> saveSession(ActivitySession session) async {
    final sessions = _sessions.putIfAbsent(session.ownerUid, () => []);
    sessions.removeWhere((item) => item.id == session.id);
    sessions.insert(0, session);
  }

  @override
  Future<List<ActivitySession>> getSessions({
    required String ownerUid,
    DateTime? startInclusive,
    DateTime? endExclusive,
    bool includeRoute = true,
  }) async {
    final sessions = _sessions[ownerUid] ?? const <ActivitySession>[];
    return List.unmodifiable(
      sessions.where((session) {
        final startedAt = session.startedAt;
        return (startInclusive == null || !startedAt.isBefore(startInclusive)) &&
            (endExclusive == null || startedAt.isBefore(endExclusive));
      }).map((session) {
        if (includeRoute || session.route.isEmpty) return session;
        return ActivitySession(
          id: session.id,
          ownerUid: session.ownerUid,
          activityName: session.activityName,
          durationSeconds: session.durationSeconds,
          estimatedDistanceMeters: session.estimatedDistanceMeters,
          feeling: session.feeling,
          routeSaved: session.routeSaved,
          startedAt: session.startedAt,
          endedAt: session.endedAt,
          route: const [],
          inputSource: session.resolvedSource,
        );
      }),
    );
  }
}
