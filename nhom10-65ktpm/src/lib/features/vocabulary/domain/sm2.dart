import 'dart:math' as math;

// THUẬT TOÁN ÔN TẬP SM-2
// Vào: trạng thái cũ của thẻ + mức nhớ người học bấm.
// Ra:  trạng thái mới, trong đó có ngày ôn tiếp theo.
// File này chỉ tính toán, không đọc/ghi dữ liệu và không biết gì về giao diện.

/// Bốn nút khi ôn thẻ. [quality] là điểm nhớ q trong công thức SM-2.
enum ReviewGrade {
  forgot(1, 'Quên'),
  hard(3, 'Khó'),
  good(4, 'Nhớ'),
  easy(5, 'Dễ');

  const ReviewGrade(this.quality, this.label);

  final int quality;
  final String label;

  /// Từ 3 điểm trở lên được tính là nhớ.
  bool get isCorrect => quality >= 3;
}

/// Lịch ôn của một thẻ.
class Sm2State {
  const Sm2State({
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    required this.dueAt,
  });

  /// EF, độ dễ của thẻ: càng cao thì lịch ôn càng giãn nhanh.
  final double easeFactor;

  /// Khoảng cách tới lần ôn sau, tính bằng ngày.
  final int intervalDays;

  /// Số lần nhớ liên tiếp. Bấm Quên thì về 0.
  final int repetitions;

  /// Thời điểm đến hạn ôn.
  final DateTime dueAt;

  bool isDue(DateTime now) => !dueAt.isAfter(now);
}

class Sm2 {
  static const double minEase = 1.3;

  /// Tính lịch mới sau một lần ôn.
  static Sm2State review(Sm2State s, int quality, DateTime now) {
    assert(quality >= 0 && quality <= 5);
    final q = quality.clamp(0, 5);

    // Bước 1: cập nhật độ dễ.
    final ef = _nextEase(s.easeFactor, q);

    // Bước 2: nhớ thì đếm thêm một lần, quên thì đếm lại từ đầu.
    final repetitions = q < 3 ? 0 : s.repetitions + 1;

    // Bước 3: tính số ngày chờ, rồi suy ra ngày ôn.
    final interval = _nextInterval(repetitions, s.intervalDays, ef);

    return Sm2State(
      easeFactor: double.parse(ef.toStringAsFixed(4)),
      intervalDays: interval,
      repetitions: repetitions,
      dueAt: now.add(Duration(days: interval)),
    );
  }

  /// EF' = EF + (0.1 − (5 − q)(0.08 + (5 − q)·0.02)), không thấp hơn 1.3.
  /// Kết quả: Quên −0.54, Khó −0.14, Nhớ giữ nguyên, Dễ +0.1.
  ///
  /// SM-2 gốc giữ nguyên EF khi q < 3; ở đây EF giảm cả khi bấm Quên.
  static double _nextEase(double ease, int q) {
    final next = ease + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
    return math.max(minEase, next);
  }

  /// Quên hoặc nhớ lần 1: 1 ngày. Nhớ lần 2: 6 ngày.
  /// Từ lần 3: khoảng cách cũ × EF. Ví dụ bấm Nhớ liên tục: 1, 6, 15, 38 ngày.
  static int _nextInterval(int repetitions, int previousDays, double ef) {
    if (repetitions <= 1) return 1;
    if (repetitions == 2) return 6;
    return (previousDays * ef).round();
  }
}
