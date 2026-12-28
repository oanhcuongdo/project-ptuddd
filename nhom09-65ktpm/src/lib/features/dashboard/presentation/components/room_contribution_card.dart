import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/presentation/styles/chat_styles.dart';
import '../../data/models/learning_activity_model.dart';

/// Card phân bổ thời lượng & chuỗi theo từng phòng đang tham gia (giống phần repo bar của GitHub).
/// Bấm vào 1 phòng để lọc nhanh toàn bộ Heatmap & Biểu đồ theo đúng phòng đó.
class RoomContributionCard extends StatelessWidget {
  final List<RoomActivityStat> rooms;
  final int selectedYear;
  final String? selectedRoomId;
  final ValueChanged<String?> onSelectRoom;

  const RoomContributionCard({
    super.key,
    required this.rooms,
    required this.selectedYear,
    required this.selectedRoomId,
    required this.onSelectRoom,
  });

  @override
  Widget build(BuildContext context) {
    final maxMinutes = rooms.fold<int>(
      0,
      (prev, r) => r.totalMinutes > prev ? r.totalMinutes : prev,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ChatStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.forum_rounded,
                size: 19,
                color: ChatStyles.tealPrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Phân bổ theo phòng học (${rooms.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (selectedRoomId != null)
                TextButton(
                  onPressed: () => onSelectRoom(null),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Xem tất cả',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Bấm vào một phòng để lọc riêng biểu đồ & ma trận nhiệt năm $selectedYear',
            style: ChatStyles.metaText,
          ),
          const SizedBox(height: 14),
          if (rooms.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2ECEE)),
              ),
              child: const Text(
                'Bạn chưa tham gia phòng học nào. Vào mục Phòng học để tham gia cùng mọi người nhé!',
                style: TextStyle(fontSize: 12.8, color: AppColors.textMuted),
              ),
            )
          else
            Column(
              children: rooms.map((room) {
                final isSelected = selectedRoomId == room.conversationId;
                final ratio = maxMinutes > 0
                    ? (room.totalMinutes / maxMinutes).clamp(0.0, 1.0)
                    : 0.0;

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelectRoom(
                    isSelected ? null : room.conversationId,
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? ChatStyles.tealSoftBg
                          : const Color(0xFFF8FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? ChatStyles.tealPrimary
                            : const Color(0xFFE2ECEE),
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                room.roomName,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _RoomStreakChip(room: room),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${room.targetLang} • ${room.levelLabel} • ${room.sessionCount} buổi',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              '${room.totalMinutes} phút',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: ChatStyles.tealDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: room.totalMinutes > 0
                                ? ratio.clamp(0.06, 1.0)
                                : 0,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              ChatStyles.tealPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _RoomStreakChip extends StatelessWidget {
  final RoomActivityStat room;

  const _RoomStreakChip({required this.room});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final String text;
    if (room.isLitToday) {
      bg = AppColors.streakBg;
      fg = const Color(0xFFC2410C);
      text = '🔥 ${room.currentStreak} ngày';
    } else if (room.isAtRisk) {
      bg = const Color(0xFFFFFBEB);
      fg = const Color(0xFFB45309);
      text = '⏳ ${room.currentStreak} ngày';
    } else if (room.bestStreak > 0) {
      bg = const Color(0xFFF1F5F9);
      fg = AppColors.textSecondary;
      text = 'Kỷ lục ${room.bestStreak}';
    } else {
      bg = const Color(0xFFF1F5F9);
      fg = AppColors.textMuted;
      text = '0 ngày';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Dòng thời gian Nhật ký hoạt động các buổi Video Call gần đây (kiểu Contribution activity GitHub).
class RecentActivityTimelineCard extends StatelessWidget {
  final List<LearningSessionRecord> records;
  final int selectedYear;
  final String? selectedRoomName;

  const RecentActivityTimelineCard({
    super.key,
    required this.records,
    required this.selectedYear,
    this.selectedRoomName,
  });

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$dd/$mo/${local.year} • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final displayed = records.take(12).toList();
    final subtitle = selectedRoomName != null
        ? 'Các buổi Video Call trong năm $selectedYear tại phòng "$selectedRoomName"'
        : 'Các buổi Video Call đã ghi nhận trong năm $selectedYear';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ChatStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 19,
                color: AppColors.streakOrange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nhật ký hoạt động ($selectedYear)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${records.length} buổi',
                style: ChatStyles.metaText,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: ChatStyles.metaText),
          const SizedBox(height: 14),
          if (displayed.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2ECEE)),
              ),
              child: Text(
                'Chưa có buổi học Video Call nào được ghi nhận trong năm $selectedYear.',
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            )
          else
            Column(
              children: displayed.map((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2ECEE)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: item.streakAwarded
                              ? AppColors.streakBg
                              : const Color(0xFFE2E8F0),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.streakAwarded
                              ? Icons.local_fire_department_rounded
                              : Icons.videocam_outlined,
                          size: 18,
                          color: item.streakAwarded
                              ? AppColors.streakOrange
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.roomName} • ${item.sessionTitle}',
                              style: const TextStyle(
                                fontSize: 13.2,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${_formatTime(item.activityDate)} • Học ${item.attendedMinutes} phút',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: item.streakAwarded
                              ? AppColors.streakBg
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.streakAwarded
                              ? '+1 chuỗi 🔥'
                              : 'Chưa đủ ${item.minMinutes}p',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: item.streakAwarded
                                ? const Color(0xFFC2410C)
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
