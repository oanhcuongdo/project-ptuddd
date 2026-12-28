import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/rules/daily_nutrition.dart';

/// Những gì đang có trong "Bát hôm nay".
class BowlContent {
  const BowlContent({this.fill = 0, this.veg = false, this.protein = false});

  /// Bát đầy đủ, dùng cho màn hình đăng nhập và icon.
  static const full = BowlContent(fill: 3, veg: true, protein: true);

  factory BowlContent.of(DailyNutrition day) => BowlContent(
        fill: day.mealCount.clamp(0, 3),
        veg: day.vegMeals > 0,
        protein: day.proteinMeals > 0,
      );

  /// 0 = bát trống, 3 = đầy cơm (tính theo số bữa đã ghi).
  final int fill;
  final bool veg;
  final bool protein;

  @override
  bool operator ==(Object other) =>
      other is BowlContent && other.fill == fill && other.veg == veg && other.protein == protein;

  @override
  int get hashCode => Object.hash(fill, veg, protein);
}

/// Chiếc bát đại diện cho ứng dụng. Bát đầy dần theo nhật ký trong ngày.
///
/// Không có nét mặt buồn hay chê trách: bát trống chỉ nhìn lên chờ món.
class BowlMascot extends StatelessWidget {
  const BowlMascot({super.key, this.content = BowlContent.full, this.size = 120});

  final BowlContent content;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: BowlPainter(content)),
      );
}

/// Bát nảy nhẹ khi có thêm món hoặc khi [trigger] đổi.
class HoppingBowl extends StatefulWidget {
  const HoppingBowl({super.key, required this.content, required this.trigger, this.size = 120});

  final BowlContent content;
  final Object trigger;
  final double size;

  @override
  State<HoppingBowl> createState() => _HoppingBowlState();
}

class _HoppingBowlState extends State<HoppingBowl> with SingleTickerProviderStateMixin {
  late final AnimationController _hop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(HoppingBowl oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = oldWidget.trigger != widget.trigger || oldWidget.content != widget.content;
    if (changed && !MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _hop,
        child: BowlMascot(content: widget.content, size: widget.size),
        builder: (context, child) {
          final wave = math.sin(_hop.value * math.pi);
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.translationValues(0, -widget.size * 0.09 * wave, 0)
              ..rotateZ(0.05 * math.sin(_hop.value * 2 * math.pi)),
            child: child,
          );
        },
      );
}

class BowlPainter extends CustomPainter {
  const BowlPainter(this.content);

  final BowlContent content;

  static const _ceramic = Color(0xFFFFFFFF);
  static const _shade = Color(0xFFE3EAE2);
  static const _inside = Color(0xFFCFDACF);
  static const _green = Color(0xFF0B6B4B);
  static const _leaf = Color(0xFF3FA66B);
  static const _leafDark = Color(0xFF1F8052);
  static const _rice = Color(0xFFFFFBEF);
  static const _riceLine = Color(0xFFEBDFBE);
  static const _wood = Color(0xFF9A5B2B);
  static const _cheek = Color(0xFFFFB199);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final fill = Paint()..isAntiAlias = true;
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const rim = Rect.fromLTRB(12, 44, 108, 66);
    final inner = rim.deflate(4);

    // Bóng dưới chân bát.
    canvas.drawOval(
      const Rect.fromLTRB(34, 108, 86, 116),
      fill..color = AppColors.ink.withValues(alpha: 0.12),
    );

    // Đũa gác sau miệng bát.
    canvas.drawLine(const Offset(80, 54), const Offset(107, 12), line(_wood, 4));
    canvas.drawLine(const Offset(88, 56), const Offset(115, 20), line(_wood, 4));

    // Miệng bát và lòng bát.
    canvas.drawOval(rim, fill..color = _ceramic);
    canvas.drawOval(inner, fill..color = _inside);

    if (content.fill > 0) _food(canvas, inner, fill, line);

    // Thân bát, mép trên là nửa dưới của miệng bát.
    final body = Path()
      ..moveTo(12, 55)
      ..arcTo(rim, math.pi, -math.pi, false)
      ..cubicTo(108, 84, 94, 106, 74, 106)
      ..lineTo(46, 106)
      ..cubicTo(26, 106, 12, 84, 12, 55)
      ..close();
    canvas.drawPath(body, fill..color = _ceramic);
    canvas.drawArc(rim, 0, math.pi, false, line(_ceramic, 2.4));
    canvas.save();
    canvas.clipPath(body);
    // Mảng tối bên phải tạo khối.
    canvas.drawPath(
      Path()
        ..moveTo(108, 50)
        ..cubicTo(106, 86, 88, 102, 62, 108)
        ..lineTo(112, 112)
        ..close(),
      fill..color = _shade,
    );
    // Vành men xanh.
    canvas.drawArc(rim.shift(const Offset(0, 6)), 0, math.pi, false, line(_green, 3.2));
    canvas.restore();
    // Chân bát.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(46, 104, 74, 111), const Radius.circular(3)),
      fill..color = _green,
    );

    _face(canvas, fill, line);
    canvas.restore();
  }

  void _food(Canvas canvas, Rect inner, Paint fill, Paint Function(Color, double) line) {
    final top = 47.0 - content.fill * 6;
    canvas.save();
    // Món ăn chỉ lộ phần phía trên mép trước của bát.
    canvas.clipPath(Path()
      ..moveTo(-10, -10)
      ..lineTo(130, -10)
      ..lineTo(130, 55)
      ..lineTo(inner.right, 55)
      ..arcTo(inner, 0, math.pi, false)
      ..lineTo(-10, 55)
      ..close());

    if (content.veg) {
      _leafShape(canvas, const Offset(30, 54), -0.62, 36, _leafDark, fill, line);
      _leafShape(canvas, const Offset(38, 52), -0.16, 42, _leaf, fill, line);
    }
    final rice = Path()
      ..moveTo(18, 58)
      ..cubicTo(24, top + 4, 42, top, 60, top)
      ..cubicTo(80, top, 96, top + 4, 102, 58)
      ..quadraticBezierTo(60, 72, 18, 58)
      ..close();
    canvas.drawPath(rice, fill..color = _rice);
    canvas.drawPath(rice, line(_riceLine, 1.4));
    for (final (dx, dy, turn) in const [
      (52.0, 8.0, 0.5), (61.0, 13.0, -0.6), (45.0, 15.0, -0.2), (56.0, 20.0, 0.9), (36.0, 21.0, 0.4),
    ]) {
      canvas.save();
      canvas.translate(dx, top + dy);
      canvas.rotate(turn);
      canvas.drawLine(const Offset(-1.8, 0), const Offset(1.8, 0), line(_riceLine, 1.8));
      canvas.restore();
    }
    if (content.protein) {
      canvas.save();
      canvas.translate(77, top + 13);
      canvas.rotate(0.22);
      const egg = Rect.fromLTRB(-15, -11, 15, 11);
      canvas.drawOval(egg, fill..color = _ceramic);
      canvas.drawOval(egg, line(_riceLine, 1.4));
      canvas.drawCircle(const Offset(1, 0), 6.6, fill..color = const Color(0xFFF59A23));
      canvas.drawCircle(const Offset(-1.2, -2), 1.8, fill..color = const Color(0xFFFFC97A));
      canvas.restore();
    }
    canvas.restore();
  }

  void _leafShape(Canvas canvas, Offset base, double turn, double length, Color color, Paint fill,
      Paint Function(Color, double) line) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(turn);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(-length * .42, -length * .35, -length * .3, -length * .85, 0, -length)
        ..cubicTo(length * .3, -length * .85, length * .42, -length * .35, 0, 0)
        ..close(),
      fill..color = color,
    );
    canvas.drawLine(Offset(0, -length * .12), Offset(0, -length * .78),
        line(Colors.white.withValues(alpha: 0.45), 1.6));
    canvas.restore();
  }

  void _face(Canvas canvas, Paint fill, Paint Function(Color, double) line) {
    const ink = AppColors.ink;
    final waiting = content.fill == 0;
    canvas.drawOval(const Rect.fromLTRB(30, 86, 41, 92), fill..color = _cheek);
    canvas.drawOval(const Rect.fromLTRB(79, 86, 90, 92), fill..color = _cheek);
    for (final x in const [45.0, 75.0]) {
      if (waiting) {
        canvas.drawCircle(Offset(x, 81), 4.6, fill..color = ink);
        canvas.drawCircle(Offset(x + 1, 78.8), 1.7, fill..color = Colors.white);
      } else {
        canvas.drawArc(Rect.fromCenter(center: Offset(x, 83), width: 10, height: 9), math.pi,
            math.pi, false, line(ink, 3));
      }
    }
    if (waiting) {
      canvas.drawArc(Rect.fromCenter(center: const Offset(60, 87), width: 9, height: 7), 0.2,
          math.pi - 0.4, false, line(ink, 2.6));
    } else {
      final smile = Path()
        ..moveTo(53, 87)
        ..quadraticBezierTo(60, 89, 67, 87)
        ..quadraticBezierTo(66, 96, 60, 96)
        ..quadraticBezierTo(54, 96, 53, 87)
        ..close();
      canvas.drawPath(smile, fill..color = ink);
      canvas.save();
      canvas.clipPath(smile);
      canvas.drawOval(const Rect.fromLTRB(55, 92, 65, 100), fill..color = const Color(0xFFF07F66));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BowlPainter oldDelegate) => oldDelegate.content != content;
}
