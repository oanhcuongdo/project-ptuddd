import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../providers/sleep_provider.dart';
import '../../data/models/sleep_record_model.dart';

class SleepHistoryScreen extends StatelessWidget {
  const SleepHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch Sử Giấc Ngủ')),
      body: Consumer<SleepProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final records = provider.records;

          if (records.isEmpty) {
            return const Center(
              child: Text('Bạn chưa có nhật ký giấc ngủ nào.'),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.loadData,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.nightlight_round,
                              color: AppTheme.accentCyan,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                TimeUtils.formatDateTime(record.sleepTime),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Sửa',
                              icon: const Icon(
                                Icons.edit,
                                color: AppTheme.accentCyan,
                              ),
                              onPressed: () => _editRecord(context, record),
                            ),
                            IconButton(
                              tooltip: 'Xóa',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => _deleteRecord(context, record),
                            ),
                          ],
                        ),
                        const Divider(),
                        Text(
                          'Thức dậy: ${TimeUtils.formatDateTime(record.wakeTime)}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Thời lượng ngủ: ${TimeUtils.formatDuration(record.durationHours)}',
                          style: const TextStyle(
                            color: AppTheme.softGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('Số lần thức giấc: ${record.wakeUpCount}'),
                        Text('Đánh giá: ${record.feelingRating}/5 ⭐'),
                        if (record.note.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Ghi chú: ${record.note}'),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteRecord(
    BuildContext context,
    SleepRecordModel record,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa nhật ký'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa nhật ký giấc ngủ này không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && record.id != null && context.mounted) {
      await context.read<SleepProvider>().deleteSleepRecord(record.id!);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa nhật ký giấc ngủ!')),
        );
      }
    }
  }

  Future<void> _editRecord(
    BuildContext context,
    SleepRecordModel record,
  ) async {
    final noteController = TextEditingController(text: record.note);
    final wakeCountController = TextEditingController(
      text: record.wakeUpCount.toString(),
    );

    DateTime sleepTime = record.sleepTime;
    DateTime wakeTime = record.wakeTime;
    int rating = record.feelingRating;

    void normalizeOvernight() {
      var candidateWake = DateTime(
        sleepTime.year,
        sleepTime.month,
        sleepTime.day,
        wakeTime.hour,
        wakeTime.minute,
      );
      if (!candidateWake.isAfter(sleepTime)) {
        candidateWake = candidateWake.add(const Duration(days: 1));
      }
      wakeTime = candidateWake;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final previewHours =
                wakeTime.difference(sleepTime).inMinutes / 60.0;
            return AlertDialog(
              title: const Text('Sửa nhật ký giấc ngủ'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.bedtime_outlined, size: 16),
                            label: Text(
                              'Ngủ: ${TimeUtils.formatTime(sleepTime.hour, sleepTime.minute)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(sleepTime),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  sleepTime = DateTime(
                                    sleepTime.year,
                                    sleepTime.month,
                                    sleepTime.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                  normalizeOvernight();
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.wb_sunny_outlined, size: 16),
                            label: Text(
                              'Dậy: ${TimeUtils.formatTime(wakeTime.hour, wakeTime.minute)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(wakeTime),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  wakeTime = DateTime(
                                    wakeTime.year,
                                    wakeTime.month,
                                    wakeTime.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                  normalizeOvernight();
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Thời lượng: ${TimeUtils.formatDuration(previewHours)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.softGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(labelText: 'Ghi chú'),
                      maxLines: 3,
                    ),
                    TextField(
                      controller: wakeCountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Số lần thức giấc',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Đánh giá chất lượng ngủ'),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final star = index + 1;
                        return IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          onPressed: () {
                            setDialogState(() => rating = star);
                          },
                          icon: Icon(
                            star <= rating ? Icons.star : Icons.star_border,
                            color: AppTheme.softAmber,
                            size: 30,
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && context.mounted) {
      final wakeCount = int.tryParse(wakeCountController.text);

      if (wakeCount == null || wakeCount < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Số lần thức giấc không hợp lệ!')),
        );
      } else {
        final sleepProv = context.read<SleepProvider>();
        final durationHours =
            wakeTime.difference(sleepTime).inMinutes / 60.0;
        final isGoalMet =
            durationHours >= (sleepProv.goal.targetDurationHours - 0.5);
        final updatedRecord = SleepRecordModel(
          id: record.id,
          sleepTime: sleepTime,
          wakeTime: wakeTime,
          durationHours: durationHours,
          wakeUpCount: wakeCount,
          feelingRating: rating,
          note: noteController.text.trim(),
          isGoalMet: isGoalMet,
          createdAt: record.createdAt,
        );

        await sleepProv.updateSleepRecord(updatedRecord);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã cập nhật nhật ký giấc ngủ!')),
          );
        }
      }
    }

    noteController.dispose();
    wakeCountController.dispose();
  }
}
