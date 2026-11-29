import 'package:flutter/material.dart';

class SessionReviewDialog extends StatefulWidget {
  final Duration practicedDuration;

  const SessionReviewDialog({
    super.key,
    required this.practicedDuration,
  });

  @override
  State<SessionReviewDialog> createState() => _SessionReviewDialogState();
}

class _SessionReviewDialogState extends State<SessionReviewDialog> {
  int _rating = 5;
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final minutes = widget.practicedDuration.inMinutes;
    final seconds = widget.practicedDuration.inSeconds % 60;
    final practicedTime = [
      if (minutes > 0) '$minutes phút',
      if (seconds > 0) '$seconds giây',
      if (minutes == 0 && seconds == 0) '0 giây',
    ].join(' ');

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.celebration, color: Colors.orange),
          SizedBox(width: 8),
          Text('Đánh Giá Buổi Luyện Tập'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      color: colorScheme.onTertiaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bạn đã luyện tập $practicedTime.',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chấm điểm trải nghiệm buổi học:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 1; i <= 5; i++)
                  IconButton(
                    iconSize: 32,
                    icon: Icon(
                      i <= _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () {
                      setState(() => _rating = i);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Ghi chú buổi học / Từ mới cần ôn lại',
                hintText: 'Ví dụ: Cần cải thiện ngữ điệu câu hỏi...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Đánh giá hiện chưa được lưu vào tài khoản.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Bỏ qua'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('Đánh giá đã hoàn tất; chưa được lưu vào tài khoản.'),
                duration: Duration(seconds: 3),
              ),
            );
          },
          child: const Text('Hoàn tất'),
        ),
      ],
    );
  }
}
