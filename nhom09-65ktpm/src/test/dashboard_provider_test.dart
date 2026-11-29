import 'package:flutter_test/flutter_test.dart';
import 'package:buddytalk/features/dashboard/data/models/learning_activity_model.dart';
import 'package:buddytalk/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:buddytalk/features/dashboard/presentation/providers/dashboard_provider.dart';

class _FakeDashboardRepository extends DashboardRepository {
  _FakeDashboardRepository({
    DateTime? accountCreatedAt,
    this.include2025Record = true,
  }) : _accountCreatedAt = accountCreatedAt ?? DateTime(2025, 11, 1);

  final DateTime _accountCreatedAt;
  final bool include2025Record;

  @override
  bool get isReady => true;

  @override
  Future<DashboardRawData> fetchLearningActivity(String userId) async {
    return DashboardRawData(
      accountCreatedAt: _accountCreatedAt,
      joinedRooms: const [
        RoomActivityStat(
          conversationId: 'room-en',
          roomName: 'clb tiếng anh',
          targetLang: 'EN',
          levelLabel: 'A2',
          totalMinutes: 0,
          sessionCount: 0,
          currentStreak: 3,
          bestStreak: 5,
          isLitToday: true,
          isAtRisk: false,
        ),
        RoomActivityStat(
          conversationId: 'room-zh',
          roomName: 'đâs',
          targetLang: 'ZH',
          levelLabel: 'Mọi trình độ',
          totalMinutes: 0,
          sessionCount: 0,
          currentStreak: 1,
          bestStreak: 2,
          isLitToday: false,
          isAtRisk: true,
        ),
      ],
      records: [
        LearningSessionRecord(
          sessionId: 's-1',
          conversationId: 'room-en',
          roomName: 'clb tiếng anh',
          sessionTitle: 'Luyện nói tối T7',
          attendedSeconds: 1800, // 30 phút
          minMinutes: 15,
          streakAwarded: true,
          activityDate: DateTime(2026, 11, 28, 20, 0),
        ),
        LearningSessionRecord(
          sessionId: 's-2',
          conversationId: 'room-zh',
          roomName: 'đâs',
          sessionTitle: 'Giao tiếp tiếng Trung',
          attendedSeconds: 900, // 15 phút
          minMinutes: 15,
          streakAwarded: true,
          activityDate: DateTime(2026, 11, 28, 14, 0),
        ),
        LearningSessionRecord(
          sessionId: 's-3',
          conversationId: 'room-en',
          roomName: 'clb tiếng anh',
          sessionTitle: 'Luyện phát âm',
          attendedSeconds: 600, // 10 phút
          minMinutes: 10,
          streakAwarded: true,
          activityDate: DateTime(2026, 10, 5, 19, 30),
        ),
        if (include2025Record)
          LearningSessionRecord(
            sessionId: 's-4',
            conversationId: 'room-en',
            roomName: 'clb tiếng anh',
            sessionTitle: 'Ôn tập năm cũ',
            attendedSeconds: 1200, // 20 phút năm 2025
            minMinutes: 15,
            streakAwarded: true,
            activityDate: DateTime(2025, 12, 20, 21, 0),
          ),
      ],
    );
  }
}

void main() {
  test('DashboardProvider tổng hợp đúng Heatmap 365 ngày, lọc Năm & Phòng học', () async {
    final provider = DashboardProvider(
      repository: _FakeDashboardRepository(),
      clock: DateTime(2026, 11, 29, 9, 0),
    );

    await provider.loadDashboard('u-1');

    expect(provider.selectedYear, 2026);
    expect(provider.availableYears, equals([2026, 2025]));
    expect(provider.totalMinutesInYear, 55); // 30 + 15 + 10
    expect(provider.totalSessionsInYear, 3);
    expect(provider.activeDaysInYear, 2); // 28/11 và 05/10
    expect(provider.topRoomStreak, 3);
    expect(provider.bestRoomStreak, 5);
    expect(provider.topStreakRoomName, 'clb tiếng anh');

    // Kiểm tra Ma trận nhiệt 365 ngày kiểu GitHub (52–53 cột × 7 hàng)
    final weeks = provider.heatmapWeeks;
    expect(weeks.length, inInclusiveRange(52, 54));
    expect(weeks.every((w) => w.length == 7), isTrue);

    final nov28 = weeks
        .expand((w) => w)
        .firstWhere((c) => c.date == DateTime(2026, 11, 28));
    expect(nov28.totalMinutes, 45);
    expect(nov28.sessionCount, 2);
    expect(nov28.intensityLevel, 4); // >= 40 phút -> màu đậm nhất

    // Kiểm tra Biểu đồ 12 tháng
    final monthly = provider.monthlyBarPoints;
    expect(monthly.length, 12);
    expect(monthly[9].minutes, 10); // Tháng 10
    expect(monthly[10].minutes, 45); // Tháng 11

    // Kiểm tra phân bổ theo phòng (clb tiếng anh 40p đứng trên đâs 15p)
    final rooms = provider.roomBreakdown;
    expect(rooms.length, 2);
    expect(rooms.first.roomName, 'clb tiếng anh');
    expect(rooms.first.totalMinutes, 40);
    expect(rooms.last.roomName, 'đâs');
    expect(rooms.last.totalMinutes, 15);

    // Lọc riêng theo phòng 'đâs'
    provider.selectRoom('room-zh');
    expect(provider.totalMinutesInYear, 15);
    expect(provider.totalSessionsInYear, 1);
    expect(provider.topRoomStreak, 1);

    // Đổi sang năm 2025 & xem tất cả phòng
    provider.selectRoom(null);
    provider.selectYear(2025);
    expect(provider.totalMinutesInYear, 20);
    expect(provider.totalSessionsInYear, 1);
    expect(provider.monthlyBarPoints[11].minutes, 20); // Tháng 12/2025
  });

  test('Danh sách năm tự động bắt đầu từ năm tạo tài khoản và tiến lên theo năm hiện tại', () async {
    // Tài khoản tạo năm 2026, hiện tại là 2026 -> chỉ hiện [2026]
    final provider2026 = DashboardProvider(
      repository: _FakeDashboardRepository(
        accountCreatedAt: DateTime(2026, 11, 15),
        include2025Record: false,
      ),
      clock: DateTime(2026, 11, 29),
    );
    await provider2026.loadDashboard('u-new');
    expect(provider2026.availableYears, equals([2026]));

    // Sang năm 2028 -> tự động tiến lên thành [2028, 2027, 2026]
    final provider2028 = DashboardProvider(
      repository: _FakeDashboardRepository(
        accountCreatedAt: DateTime(2026, 11, 15),
        include2025Record: false,
      ),
      clock: DateTime(2028, 3, 10),
    );
    await provider2028.loadDashboard('u-new');
    expect(provider2028.availableYears, equals([2028, 2027, 2026]));
  });
}
