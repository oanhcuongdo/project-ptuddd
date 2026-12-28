import '../entities/activity_session.dart';

abstract class ActivityRepository {
  Future<void> saveSession(ActivitySession session);

  /// Filters by session start time. Summary consumers can leave route points unloaded.
  Future<List<ActivitySession>> getSessions({
    required String ownerUid,
    DateTime? startInclusive,
    DateTime? endExclusive,
    bool includeRoute = true,
  });
}
