import 'package:flutter/material.dart';

import '../../domain/enums.dart';

/// Hình minh họa nhỏ, vẽ bằng nét vector nên không cần tệp ảnh.
enum FoodArtKind { drink, mainDish, snack, dessert, leaf }

class FoodArt extends StatelessWidget {
  const FoodArt(this.kind, {super.key, this.size = 36, this.muted = false});

  FoodArt.category(FoodCategory category, {super.key, this.size = 36, this.muted = false})
      : kind = switch (category) {
          FoodCategory.drink => FoodArtKind.drink,
          FoodCategory.mainDish => FoodArtKind.mainDish,
          FoodCategory.snack => FoodArtKind.snack,
          FoodCategory.dessert => FoodArtKind.dessert,
        };

  final FoodArtKind kind;
  final double size;

  /// Chỉ vẽ viền mờ, dùng cho lượt chưa dùng tới.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _FoodArtPainter(kind, muted ? outline : null),
      ),
    );
  }
}

/// Nền tròn cho hình món.
class FoodBadge extends StatelessWidget {
  const FoodBadge({super.key, required this.category, this.size = 48});

  final FoodCategory category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          shape: BoxShape.circle,
        ),
        child: FoodArt.category(category, size: size * 0.68),
      );
}

class _FoodArtPainter extends CustomPainter {
  const _FoodArtPainter(this.kind, this.outline);

  final FoodArtKind kind;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    switch (kind) {
      case FoodArtKind.drink:
        _drink(canvas);
      case FoodArtKind.mainDish:
        _mainDish(canvas);
      case FoodArtKind.snack:
        _snack(canvas);
      case FoodArtKind.dessert:
        _dessert(canvas);
      case FoodArtKind.leaf:
        _leaf(canvas);
    }
  }

  void _shape(Canvas canvas, Path path, Color color) {
    final muted = outline;
    canvas.drawPath(
      path,
      muted == null
          ? (Paint()..color = color)
          : (Paint()
            ..color = muted
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round),
    );
  }

  void _detail(Canvas canvas, Offset from, Offset to, Color color, double width) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = outline ?? color
        ..strokeWidth = outline == null ? width : 2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drink(Canvas canvas) {
    _detail(canvas, const Offset(26, 14), const Offset(31, 3), const Color(0xFF0B6B4B), 3.2);
    final cup = Path()
      ..moveTo(12, 15)
      ..lineTo(36, 15)
      ..lineTo(33, 42)
      ..quadraticBezierTo(32.8, 45, 30, 45)
      ..lineTo(18, 45)
      ..quadraticBezierTo(15.2, 45, 15, 42)
      ..close();
    _shape(canvas, cup, const Color(0xFFD9A06B));
    if (outline == null) {
      canvas.save();
      canvas.clipPath(cup);
      canvas.drawRect(const Rect.fromLTRB(10, 13, 38, 21), Paint()..color = const Color(0xFFF3D9B8));
      for (final o in const [
        Offset(18, 41), Offset(23, 42), Offset(28.5, 41), Offset(20.5, 37), Offset(26, 37), Offset(31, 37.5),
      ]) {
        canvas.drawCircle(o, 2.4, Paint()..color = const Color(0xFF4A2A1A));
      }
      canvas.restore();
    }
    _shape(
      canvas,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            const Rect.fromLTRB(10, 11, 38, 16), const Radius.circular(2.5))),
      const Color(0xFF0B6B4B),
    );
  }

  void _mainDish(Canvas canvas) {
    _detail(canvas, const Offset(32, 20), const Offset(43, 5), const Color(0xFF9A5B2B), 2.4);
    _detail(canvas, const Offset(28, 18), const Offset(37, 3), const Color(0xFF9A5B2B), 2.4);
    _shape(
      canvas,
      Path()
        ..moveTo(9, 25)
        ..quadraticBezierTo(14, 13, 24, 13)
        ..quadraticBezierTo(35, 13, 39, 25)
        ..close(),
      const Color(0xFFFFFBEF),
    );
    if (outline == null) {
      canvas.drawOval(const Rect.fromLTRB(23, 15, 36, 25), Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(29.5, 20), 3.2, Paint()..color = const Color(0xFFF59A23));
    }
    _shape(
      canvas,
      Path()
        ..moveTo(5, 24)
        ..lineTo(43, 24)
        ..quadraticBezierTo(42, 41, 29, 43)
        ..lineTo(19, 43)
        ..quadraticBezierTo(6, 41, 5, 24)
        ..close(),
      const Color(0xFF0B6B4B),
    );
    if (outline == null) {
      _detail(canvas, const Offset(8, 28.5), const Offset(40, 28.5), const Color(0xFFBFE5CC), 2);
    }
  }

  void _snack(Canvas canvas) {
    for (final (x, top, tilt) in const [(14.0, 9.0, -2.0), (20.0, 4.0, -1.0), (26.0, 6.0, 1.0), (32.0, 9.0, 3.0)]) {
      _detail(canvas, Offset(x, 27), Offset(x + tilt, top), const Color(0xFFF5B437), 4.6);
    }
    final box = Path()
      ..moveTo(9, 20)
      ..quadraticBezierTo(24, 29, 39, 20)
      ..lineTo(35.5, 42)
      ..quadraticBezierTo(35, 45, 32, 45)
      ..lineTo(16, 45)
      ..quadraticBezierTo(13, 45, 12.5, 42)
      ..close();
    _shape(canvas, box, const Color(0xFFE4623C));
    if (outline == null) {
      canvas.drawCircle(const Offset(24, 35), 4.4, Paint()..color = const Color(0xFFFFE2B0));
    }
  }

  void _dessert(Canvas canvas) {
    _shape(
      canvas,
      Path()..addOval(const Rect.fromLTRB(3, 34, 45, 44)),
      const Color(0xFFBFE5CC),
    );
    _shape(
      canvas,
      Path()
        ..moveTo(14, 14)
        ..lineTo(34, 14)
        ..lineTo(39, 36)
        ..quadraticBezierTo(24, 42, 9, 36)
        ..close(),
      const Color(0xFFFFCF5C),
    );
    if (outline == null) {
      canvas.drawPath(
        Path()
          ..moveTo(14, 14)
          ..quadraticBezierTo(24, 9, 34, 14)
          ..lineTo(35.6, 21)
          ..quadraticBezierTo(33, 26, 30, 21)
          ..quadraticBezierTo(27, 18, 24, 23)
          ..quadraticBezierTo(20, 28, 17.5, 21)
          ..quadraticBezierTo(15, 18, 12.4, 21)
          ..close(),
        Paint()..color = const Color(0xFF9A4F1D),
      );
    }
  }

  void _leaf(Canvas canvas) {
    _shape(
      canvas,
      Path()
        ..moveTo(9, 40)
        ..cubicTo(2, 18, 18, 6, 42, 6)
        ..cubicTo(43, 30, 30, 45, 9, 40)
        ..close(),
      const Color(0xFF3FA66B),
    );
    _detail(canvas, const Offset(7, 43), const Offset(30, 18), const Color(0xFF1F8052), 2.4);
  }

  @override
  bool shouldRepaint(_FoodArtPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.outline != outline;
}
