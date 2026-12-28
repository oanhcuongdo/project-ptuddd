import '../../../../core/database/database_tables.dart';
import '../../../../core/network/supabase_config.dart';
import '../../../chat/data/models/conversation_model.dart';
import '../models/learning_activity_model.dart';

/// Repository truy xuất 100% trực tuyến trên Supabase cho Dashboard học tập:
/// - Lịch sử điểm danh Video Call (`room_meet_attendance` + `room_meet_sessions`)
/// - Danh sách phòng đang tham gia & chuỗi lửa phòng (`conversation_members` + `conversations`)
class DashboardRepository {
  bool get isReady => SupabaseConfig.isConfigured;

  Future<DashboardRawData> fetchLearningActivity(String userId) async {
    final client = SupabaseConfig.client;

    // 0. Lấy ngày tạo tài khoản thật từ bảng `users` (fallback `profiles`) để tạo mốc năm bắt đầu
    DateTime? accountCreatedAt;
    try {
      final userRow = await client
          .from(DatabaseTables.users)
          .select('created_at')
          .eq('id', userId)
          .maybeSingle();
      if (userRow?['created_at'] != null) {
        accountCreatedAt = DateTime.tryParse(userRow!['created_at'].toString());
      }
      if (accountCreatedAt == null) {
        final profileRow = await client
            .from(DatabaseTables.profiles)
            .select('created_at')
            .eq('user_id', userId)
            .maybeSingle();
        if (profileRow?['created_at'] != null) {
          accountCreatedAt =
              DateTime.tryParse(profileRow!['created_at'].toString());
        }
      }
    } catch (_) {}

    // 1. Lấy các phòng nhóm người dùng đang tham gia kèm chuỗi lửa phòng
    final joinedRooms = <RoomActivityStat>[];
    final convNameMap = <String, String>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    try {
      final memberRows = await client
          .from(DatabaseTables.conversationMembers)
          .select(
            'conversation_id, status, streak_count, best_streak, last_chat_date',
          )
          .eq('user_id', userId);

      final approvedMembers = memberRows
          .where((r) => (r['status'] as String? ?? 'approved') == 'approved')
          .toList();

      if (approvedMembers.isNotEmpty) {
        final convIds = approvedMembers
            .map<String>((r) => r['conversation_id'].toString())
            .toSet()
            .toList();

        final convRows = await client
            .from(DatabaseTables.conversations)
            .select('id, name, type, target_lang, level')
            .inFilter('id', convIds);

        final convById = <String, Map<String, dynamic>>{};
        for (final c in convRows) {
          final id = c['id'].toString();
          convById[id] = c;
          final name = (c['name'] as String?)?.trim() ?? '';
          convNameMap[id] = name.isNotEmpty ? name : 'Phòng học';
        }

        for (final m in approvedMembers) {
          final cid = m['conversation_id'].toString();
          final conv = convById[cid];
          if (conv == null) continue;
          if ((conv['type'] as String? ?? 'group') != 'group') continue;

          final rawStreak = (m['streak_count'] as num?)?.toInt() ?? 0;
          final rawBest = (m['best_streak'] as num?)?.toInt() ?? 0;
          final lastDate = ConversationModel.parseDateOnly(m['last_chat_date']);
          final diffDays =
              lastDate == null ? 9999 : today.difference(lastDate).inDays;
          final effectiveStreak =
              (rawStreak > 0 && diffDays <= 1) ? rawStreak : 0;
          final rawLevel = (conv['level'] as String?)?.trim();

          joinedRooms.add(
            RoomActivityStat(
              conversationId: cid,
              roomName: convNameMap[cid] ?? 'Phòng học',
              targetLang: (conv['target_lang'] as String? ?? 'en').toUpperCase(),
              levelLabel: (rawLevel == null || rawLevel.isEmpty)
                  ? 'Mọi trình độ'
                  : rawLevel.toUpperCase(),
              totalMinutes: 0,
              sessionCount: 0,
              currentStreak: effectiveStreak,
              bestStreak: rawBest > effectiveStreak ? rawBest : effectiveStreak,
              isLitToday: rawStreak > 0 && diffDays == 0,
              isAtRisk: rawStreak > 0 && diffDays == 1,
            ),
          );
        }
      }
    } catch (_) {}

    // 2. Lấy toàn bộ bản ghi điểm danh Video Call của người dùng (phục vụ lọc theo năm & phòng)
    final records = <LearningSessionRecord>[];
    try {
      final attRows = await client
          .from(DatabaseTables.roomMeetAttendance)
          .select('session_id, attended_seconds, streak_awarded, updated_at')
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(500);

      if (attRows.isNotEmpty) {
        final sessionIds = attRows
            .map<String>((r) => r['session_id'].toString())
            .toSet()
            .toList();

        final sessionRows = await client
            .from(DatabaseTables.roomMeetSessions)
            .select('id, conversation_id, title, min_minutes')
            .inFilter('id', sessionIds);

        final sessionById = <String, Map<String, dynamic>>{
          for (final s in sessionRows) s['id'].toString(): s,
        };

        // Tra cứu thêm tên phòng cho các phòng cũ đã từng học (kể cả khi đã rời phòng)
        final missingConvIds = sessionRows
            .map<String>((s) => s['conversation_id'].toString())
            .where((cid) => !convNameMap.containsKey(cid))
            .toSet()
            .toList();

        if (missingConvIds.isNotEmpty) {
          final extraConvs = await client
              .from(DatabaseTables.conversations)
              .select('id, name')
              .inFilter('id', missingConvIds);
          for (final c in extraConvs) {
            final name = (c['name'] as String?)?.trim() ?? '';
            convNameMap[c['id'].toString()] =
                name.isNotEmpty ? name : 'Phòng học';
          }
        }

        for (final row in attRows) {
          final sid = row['session_id'].toString();
          final s = sessionById[sid];
          if (s == null) continue;
          final cid = s['conversation_id'].toString();
          final title = (s['title'] as String?)?.trim() ?? 'Buổi học Video Call';
          final updatedAt = row['updated_at'] != null
              ? (DateTime.tryParse(row['updated_at'].toString()) ?? now)
              : now;

          records.add(
            LearningSessionRecord(
              sessionId: sid,
              conversationId: cid,
              roomName: convNameMap[cid] ?? 'Phòng học',
              sessionTitle: title.isNotEmpty ? title : 'Buổi học Video Call',
              attendedSeconds: (row['attended_seconds'] as num?)?.toInt() ?? 0,
              minMinutes: (s['min_minutes'] as num?)?.toInt() ?? 15,
              streakAwarded: row['streak_awarded'] as bool? ?? false,
              activityDate: updatedAt,
            ),
          );
        }
      }
    } catch (_) {}

    return DashboardRawData(
      records: records,
      joinedRooms: joinedRooms,
      accountCreatedAt: accountCreatedAt,
    );
  }
}
