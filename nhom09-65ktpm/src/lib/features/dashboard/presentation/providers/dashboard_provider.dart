import 'package:flutter/foundation.dart';

import '../../data/models/learning_activity_model.dart';
import '../../data/repositories/dashboard_repository.dart';

enum DashboardChartRange { week7Days, year12Months }

/// Quản lý toàn bộ trạng thái & tính toán thống kê cho trang Dashboard học tập:
/// - Bộ lọc theo Năm (`2026`, `2025`, `2024`...) & theo Phòng học đang tham gia
/// - Ma trận nhiệt 365 ngày kiểu GitHub (`heatmapWeeks`: 52–53 cột tuần × 7 ngày T2->CN)
/// - Biểu đồ cột theo 7 ngày tuần này & theo 12 tháng trong năm
/// - Phân bổ thời lượng theo từng phòng học & nhật ký hoạt động
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    DashboardRepository? repository,
    DateTime? clock,
  })  : _repository = repository ?? DashboardRepository(),
        _clock = clock {
    _selectedYear = _now.year;
  }

  final DashboardRepository _repository;
  final DateTime? _clock;

  DateTime get _now => _clock ?? DateTime.now();

  List<LearningSessionRecord> _records = const [];
  List<RoomActivityStat> _joinedRooms = const [];
  DateTime? _accountCreatedAt;
  bool _isLoading = false;
  String? _errorMessage;

  late int _selectedYear;
  String? _selectedRoomId; // null = Tất cả phòng học
  DashboardChartRange _chartRange = DashboardChartRange.week7Days;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get selectedYear => _selectedYear;
  String? get selectedRoomId => _selectedRoomId;
  DashboardChartRange get chartRange => _chartRange;
  List<RoomActivityStat> get joinedRooms => _joinedRooms;

  /// Danh sách năm động bắt đầu từ năm tạo tài khoản (`users.created_at`) tiến dần tới năm hiện tại
  /// (không fix cứng 2024/2025 khi tài khoản mới tạo ở năm hiện tại).
  List<int> get availableYears {
    final currentYear = _now.year;
    var startYear = _accountCreatedAt?.toLocal().year ?? currentYear;
    for (final r in _records) {
      final y = r.activityDate.toLocal().year;
      if (y < startYear) startYear = y;
    }
    if (startYear > currentYear) startYear = currentYear;

    return [
      for (var y = currentYear; y >= startYear; y--) y,
    ];
  }

  Future<void> loadDashboard(String userId, {bool silent = false}) async {
    if (!_repository.isReady) {
      _errorMessage = 'Chưa kết nối Supabase.';
      notifyListeners();
      return;
    }

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final raw = await _repository.fetchLearningActivity(userId);
      _records = raw.records;
      _joinedRooms = raw.joinedRooms;
      _accountCreatedAt = raw.accountCreatedAt;
      if (!availableYears.contains(_selectedYear)) {
        _selectedYear = availableYears.first;
      }
      if (_selectedRoomId != null &&
          !_joinedRooms.any((r) => r.conversationId == _selectedRoomId) &&
          !_records.any((r) => r.conversationId == _selectedRoomId)) {
        _selectedRoomId = null;
      }
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Không thể tải dữ liệu Dashboard: $e';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectYear(int year) {
    if (_selectedYear == year) return;
    _selectedYear = year;
    notifyListeners();
  }

  void selectRoom(String? conversationId) {
    if (_selectedRoomId == conversationId) return;
    _selectedRoomId = conversationId;
    notifyListeners();
  }

  void setChartRange(DashboardChartRange range) {
    if (_chartRange == range) return;
    _chartRange = range;
    notifyListeners();
  }

  /// Các buổi học khớp với bộ lọc Năm & Phòng học đang chọn.
  List<LearningSessionRecord> get filteredRecords {
    return _records.where((r) {
      if (r.activityDate.toLocal().year != _selectedYear) return false;
      if (_selectedRoomId != null && r.conversationId != _selectedRoomId) {
        return false;
      }
      return true;
    }).toList();
  }

  int get totalMinutesInYear =>
      filteredRecords.fold<int>(0, (sum, r) => sum + r.attendedMinutes);

  int get totalSessionsInYear => filteredRecords.length;

  int get activeDaysInYear {
    final days = <String>{};
    for (final r in filteredRecords) {
      if (r.attendedMinutes > 0 || r.attendedSeconds > 0) {
        days.add(DashboardRawData.formatDateKey(r.localDateOnly));
      }
    }
    return days.length;
  }

  List<RoomActivityStat> get _scopedRooms => _selectedRoomId == null
      ? _joinedRooms
      : _joinedRooms
          .where((r) => r.conversationId == _selectedRoomId)
          .toList();

  int get topRoomStreak {
    var best = 0;
    for (final r in _scopedRooms) {
      if (r.currentStreak > best) best = r.currentStreak;
    }
    return best;
  }

  int get bestRoomStreak {
    var best = 0;
    for (final r in _scopedRooms) {
      if (r.bestStreak > best) best = r.bestStreak;
    }
    return best;
  }

  String? get topStreakRoomName {
    RoomActivityStat? winner;
    for (final r in _scopedRooms) {
      if (winner == null ||
          r.currentStreak > winner.currentStreak ||
          (r.currentStreak == winner.currentStreak &&
              r.bestStreak > winner.bestStreak)) {
        winner = r;
      }
    }
    if (winner == null || (winner.currentStreak == 0 && winner.bestStreak == 0)) {
      return null;
    }
    return winner.roomName;
  }

  int get activeRoomsCount =>
      _scopedRooms.where((r) => r.currentStreak > 0).length;

  /// Ma trận nhiệt 365 ngày kiểu GitHub: danh sách các cột tuần (mỗi cột gồm đúng 7 ngày T2 -> CN).
  List<List<HeatmapDayCell>> get heatmapWeeks {
    final today = DateTime(_now.year, _now.month, _now.day);
    final jan1 = DateTime(_selectedYear, 1, 1);
    final dec31 = DateTime(_selectedYear, 12, 31);

    // Lùi về Thứ 2 của tuần chứa 01/01 và tiến tới Chủ nhật của tuần chứa 31/12
    final gridStart = jan1.subtract(Duration(days: jan1.weekday - 1));
    final gridEnd = dec31.add(Duration(days: 7 - dec31.weekday));

    final statsByDay = <String, ({int minutes, int sessions})>{};
    for (final r in filteredRecords) {
      final key = DashboardRawData.formatDateKey(r.localDateOnly);
      final prev = statsByDay[key];
      statsByDay[key] = (
        minutes: (prev?.minutes ?? 0) + r.attendedMinutes,
        sessions: (prev?.sessions ?? 0) + 1,
      );
    }

    final weeks = <List<HeatmapDayCell>>[];
    var cursor = gridStart;
    while (!cursor.isAfter(gridEnd)) {
      final week = <HeatmapDayCell>[];
      for (var i = 0; i < 7; i++) {
        final day = cursor.add(Duration(days: i));
        final key = DashboardRawData.formatDateKey(day);
        final stat = statsByDay[key];
        week.add(
          HeatmapDayCell(
            date: day,
            totalMinutes: stat?.minutes ?? 0,
            sessionCount: stat?.sessions ?? 0,
            isInSelectedYear: day.year == _selectedYear,
            isToday: day == today,
          ),
        );
      }
      weeks.add(week);
      cursor = cursor.add(const Duration(days: 7));
    }
    return weeks;
  }

  /// Dữ liệu 7 cột (T2 -> CN) của tuần hiện tại (hoặc tuần cuối cùng nếu đang xem năm cũ).
  List<ActivityBarPoint> get weeklyBarPoints {
    final today = DateTime(_now.year, _now.month, _now.day);
    final anchor = _selectedYear == today.year
        ? today
        : DateTime(_selectedYear, 12, 31);
    final weekStart = anchor.subtract(Duration(days: anchor.weekday - 1));

    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final statsByDay = <String, ({int minutes, int sessions})>{};
    for (final r in filteredRecords) {
      final key = DashboardRawData.formatDateKey(r.localDateOnly);
      final prev = statsByDay[key];
      statsByDay[key] = (
        minutes: (prev?.minutes ?? 0) + r.attendedMinutes,
        sessions: (prev?.sessions ?? 0) + 1,
      );
    }

    return List<ActivityBarPoint>.generate(7, (idx) {
      final day = weekStart.add(Duration(days: idx));
      final key = DashboardRawData.formatDateKey(day);
      final stat = statsByDay[key];
      return ActivityBarPoint(
        label: day == today ? 'Hôm nay' : labels[idx],
        tooltipLabel:
            '${labels[idx]} ${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}',
        minutes: stat?.minutes ?? 0,
        sessions: stat?.sessions ?? 0,
        isHighlighted: day == today,
      );
    });
  }

  /// Dữ liệu 12 cột (Th1 -> Th12) của năm đang chọn.
  List<ActivityBarPoint> get monthlyBarPoints {
    final currentMonth = _now.month;
    final isCurrentYear = _selectedYear == _now.year;
    final mins = List<int>.filled(12, 0);
    final cnts = List<int>.filled(12, 0);

    for (final r in filteredRecords) {
      final m = r.localDateOnly.month;
      mins[m - 1] += r.attendedMinutes;
      cnts[m - 1] += 1;
    }

    return List<ActivityBarPoint>.generate(12, (idx) {
      final month = idx + 1;
      return ActivityBarPoint(
        label: 'T$month',
        tooltipLabel: 'Tháng $month/$_selectedYear',
        minutes: mins[idx],
        sessions: cnts[idx],
        isHighlighted: isCurrentYear && month == currentMonth,
      );
    });
  }

  /// Phân bổ thời lượng & số buổi theo từng phòng học trong năm đang chọn (giống Contribution activity GitHub).
  List<RoomActivityStat> get roomBreakdown {
    final minsByRoom = <String, int>{};
    final sessionsByRoom = <String, int>{};
    final nameFallback = <String, String>{};

    for (final r in _records) {
      if (r.activityDate.toLocal().year != _selectedYear) continue;
      minsByRoom[r.conversationId] =
          (minsByRoom[r.conversationId] ?? 0) + r.attendedMinutes;
      sessionsByRoom[r.conversationId] =
          (sessionsByRoom[r.conversationId] ?? 0) + 1;
      nameFallback[r.conversationId] = r.roomName;
    }

    final result = <RoomActivityStat>[];
    final seen = <String>{};

    for (final room in _joinedRooms) {
      seen.add(room.conversationId);
      result.add(
        RoomActivityStat(
          conversationId: room.conversationId,
          roomName: room.roomName,
          targetLang: room.targetLang,
          levelLabel: room.levelLabel,
          totalMinutes: minsByRoom[room.conversationId] ?? 0,
          sessionCount: sessionsByRoom[room.conversationId] ?? 0,
          currentStreak: room.currentStreak,
          bestStreak: room.bestStreak,
          isLitToday: room.isLitToday,
          isAtRisk: room.isAtRisk,
        ),
      );
    }

    for (final cid in minsByRoom.keys) {
      if (seen.contains(cid)) continue;
      result.add(
        RoomActivityStat(
          conversationId: cid,
          roomName: nameFallback[cid] ?? 'Phòng học',
          targetLang: 'EN',
          levelLabel: 'Đã rời phòng',
          totalMinutes: minsByRoom[cid] ?? 0,
          sessionCount: sessionsByRoom[cid] ?? 0,
          currentStreak: 0,
          bestStreak: 0,
          isLitToday: false,
          isAtRisk: false,
        ),
      );
    }

    result.sort((a, b) {
      final cmpMin = b.totalMinutes.compareTo(a.totalMinutes);
      if (cmpMin != 0) return cmpMin;
      final cmpStreak = b.currentStreak.compareTo(a.currentStreak);
      if (cmpStreak != 0) return cmpStreak;
      return b.bestStreak.compareTo(a.bestStreak);
    });
    return result;
  }
}
