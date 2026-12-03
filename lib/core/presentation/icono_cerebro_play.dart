import 'package:flutter/material.dart';

/// Ícono de los seminarios y clases grabadas: un cerebro de líneas con el
/// play en el medio (aprender viendo). Dibujado en una cuadrícula de 24.
class IconoCerebroPlay extends StatelessWidget {
  final double tamano;
  final Color color;

  const IconoCerebroPlay({super.key, this.tamano = 22, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(tamano),
      painter: _PintorCerebroPlay(color),
    );
  }
}

class _PintorCerebroPlay extends CustomPainter {
  final Color color;

  const _PintorCerebroPlay(this.color);

  /// Un lóbulo: de arriba al medio, bordeando por fuera. [lado] es -1 para
  /// el izquierdo y 1 para el derecho.
  static Path _lobulo(double lado) {
    Offset p(double x, double y) => Offset(12 + lado * (12 - x), y);
    const radio = Radius.circular(3);
    final horario = lado > 0;
    return Path()
      ..moveTo(12, 5)
      ..arcToPoint(p(6.7, 3.1), radius: radio, clockwise: horario)
      ..arcToPoint(p(4, 7.2), radius: radio, clockwise: horario)
      ..arcToPoint(p(2.8, 12), radius: radio, clockwise: horario)
      ..arcToPoint(p(4.5, 16.6), radius: radio, clockwise: horario)
      ..arcToPoint(p(9, 19.6), radius: radio, clockwise: horario)
      ..arcToPoint(const Offset(12, 19), radius: radio, clockwise: horario);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas
      ..drawPath(_lobulo(-1), trazo)
      ..drawPath(_lobulo(1), trazo);

    final play = Path()
      ..moveTo(10.2, 9.3)
      ..lineTo(14.8, 12)
      ..lineTo(10.2, 14.7)
      ..close();
    canvas
      ..drawPath(play, Paint()..color = color)
      ..drawPath(play, trazo..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_PintorCerebroPlay anterior) => anterior.color != color;
}
