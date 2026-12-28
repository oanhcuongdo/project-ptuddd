/// Một bản ghi buổi học Video Call đã điểm danh của người dùng (lấy từ `room_meet_attendance` + `room_meet_sessions`).
class LearningSessionRecord {
  final String sessionId;
  final String conversationId;
  final String roomName;
  final String sessionTitle;
  final int attendedSeconds;
  final int minMinutes;
  final bool streakAwarded;
  final DateTime activityDate;

  const LearningSessionRecord({
    required this.sessionId,
    required this.conversationId,
    required this.roomName,
    required this.sessionTitle,
    required this.attendedSeconds,
    required this.minMinutes,
    required this.streakAwarded,
    required this.activityDate,
  });

  /// Số phút học thực tế (làm tròn tối thiểu 1 phút nếu đã học >= 30 giây).
  int get attendedMinutes {
    if (attendedSeconds <= 0) return 0;
    final mins = attendedSeconds ~/ 60;
    if (mins > 0) return mins;
    return attendedSeconds >= 30 ? 1 : 0;
  }

  DateTime get localDateOnly {
    final local = activityDate.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}

/// Thống kê tổng hợp theo từng phòng học mà người dùng đang tham gia.
class RoomActivityStat {
  final String conversationId;
  final String roomName;
  final String targetLang;
  final String levelLabel;
  final int totalMinutes;
  final int sessionCount;
  final int currentStreak;
  final int bestStreak;
  final bool isLitToday;
  final bool isAtRisk;

  const RoomActivityStat({
    required this.conversationId,
    required this.roomName,
    required this.targetLang,
    required this.levelLabel,
    required this.totalMinutes,
    required this.sessionCount,
    required this.currentStreak,
    required this.bestStreak,
    required this.isLitToday,
    required this.isAtRisk,
  });
}

/// Một ô ngày trên Ma trận nhiệt 365 ngày kiểu GitHub (`Heatmap`).
class HeatmapDayCell {
  final DateTime date;
  final int totalMinutes;
  final int sessionCount;
  final bool isInSelectedYear;
  final bool isToday;

  const HeatmapDayCell({
    required this.date,
    required this.totalMinutes,
    required this.sessionCount,
    required this.isInSelectedYear,
    required this.isToday,
  });

  /// Mức cường độ màu (0 -> 4) giống GitHub Contribution Graph:
  /// - 0: 0 phút
  /// - 1: 1–9 phút
  /// - 2: 10–19 phút
  /// - 3: 20–39 phút
  /// - 4: >= 40 phút
  int get intensityLevel {
    if (totalMinutes <= 0) return 0;
    if (totalMinutes < 10) return 1;
    if (totalMinutes < 20) return 2;
    if (totalMinutes < 40) return 3;
    return 4;
  }
}

/// Dữ liệu 1 cột trong biểu đồ cột (7 ngày gần nhất hoặc 12 tháng trong năm).
class ActivityBarPoint {
  final String label;
  final String tooltipLabel;
  final int minutes;
  final int sessions;
  final bool isHighlighted;

  const ActivityBarPoint({
    required this.label,
    required this.tooltipLabel,
    required this.minutes,
    required this.sessions,
    this.isHighlighted = false,
  });
}

/// Dữ liệu thô tải từ Supabase cho Dashboard học tập.
class DashboardRawData {
  final List<LearningSessionRecord> records;
  final List<RoomActivityStat> joinedRooms;

  /// Thời điểm tạo tài khoản thật trên Supabase (`users.created_at`) để tính danh sách năm động.
  final DateTime? accountCreatedAt;

  const DashboardRawData({
    required this.records,
    required this.joinedRooms,
    this.accountCreatedAt,
  });

  static String formatDateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}
