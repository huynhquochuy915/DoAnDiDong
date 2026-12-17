import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Linh vật Pip, vẽ lại từ SVG trong thiết kế
class Pip extends StatelessWidget {
  final double size;
  final String mood; // happy | sad | cheer
  const Pip({super.key, this.size = 96, this.mood = 'happy'});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _PipPainter(mood));
}

class _PipPainter extends CustomPainter {
  final String mood;
  _PipPainter(this.mood);

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 100;
    Offset p(double x, double y) => Offset(x * k, y * k);
    final fill = Paint()..style = PaintingStyle.fill;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = C.ink
      ..strokeWidth = 3.5 * k
      ..strokeJoin = StrokeJoin.round;

    // cánh
    final wingY = mood == 'cheer' ? 48.0 : 67.0;
    for (final x in [10.0, 90.0]) {
      final r = Rect.fromCenter(
          center: p(x, wingY), width: 14 * k, height: 22 * k);
      canvas.drawOval(r, fill..color = C.bubble);
      canvas.drawOval(r, line);
    }
    // thân + bụng
    canvas.drawCircle(p(50, 56), 38 * k, fill..color = C.warning);
    canvas.drawCircle(p(50, 56), 38 * k, line);
    canvas.drawOval(
        Rect.fromCenter(center: p(50, 70), width: 44 * k, height: 32 * k),
        fill..color = C.cream);
    // mắt
    for (final x in [37.0, 63.0]) {
      canvas.drawCircle(p(x, 48), 9 * k, fill..color = Colors.white);
      canvas.drawCircle(p(x, 48), 9 * k, line);
      canvas.drawCircle(p(x + (x < 50 ? 1 : -1), mood == 'sad' ? 51 : 49),
          4 * k, fill..color = C.ink);
    }
    // mỏ
    final beak = Path()
      ..moveTo(43 * k, 60 * k)
      ..lineTo(57 * k, 60 * k)
      ..lineTo(50 * k, 70 * k)
      ..close();
    canvas.drawPath(beak, fill..color = C.coral);
    canvas.drawPath(beak, line);
  }

  @override
  bool shouldRepaint(_PipPainter old) => old.mood != mood;
}
