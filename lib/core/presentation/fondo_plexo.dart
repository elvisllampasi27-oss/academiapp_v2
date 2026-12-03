import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Fondo de red (plexo): puntos por toda la pantalla, unos más cerca y otros
/// más lejos, que flotan despacio y se unen con líneas cuando están cerca.
/// Su color pasa despacio de blanco a celeste, a morado y vuelve. Un solo
/// reloj y un solo pintor; con "reducir animaciones" se queda quieto.
class FondoPlexo extends StatefulWidget {
  /// Qué tanto se ve (0 a 1). Por defecto, muy tenue (7 %): acompaña sin
  /// distraer de lo que se lee.
  final double intensidad;

  const FondoPlexo({super.key, this.intensidad = 0.07});

  @override
  State<FondoPlexo> createState() => _FondoPlexoState();
}

class _FondoPlexoState extends State<FondoPlexo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (sinAnimaciones(context)) {
      _reloj.stop();
    } else if (!_reloj.isAnimating) {
      _reloj.repeat();
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PintorPlexo(reloj: _reloj, intensidad: widget.intensidad),
        ),
      ),
    );
  }
}

/// Un punto de la red: su lugar (0 a 1), su profundidad ([z]: los cercanos
/// brillan más) y cómo flota.
class _Punto {
  final double x;
  final double y;
  final double z;
  final double vaiven;
  final double ritmo;
  final double fase;

  const _Punto(this.x, this.y, this.z, this.vaiven, this.ritmo, this.fase);

  /// Siempre los mismos puntos (semilla fija).
  static final todos = _crear();

  static List<_Punto> _crear() {
    final azar = math.Random(5);
    double entre(double a, double b) => a + (b - a) * azar.nextDouble();
    return [
      for (var i = 0; i < 55; i++)
        _Punto(
          azar.nextDouble(),
          azar.nextDouble(),
          entre(0.35, 1),
          entre(5, 15),
          entre(0.2, 0.5),
          entre(0, 2 * math.pi),
        ),
    ];
  }
}

class _PintorPlexo extends CustomPainter {
  final AnimationController reloj;
  final double intensidad;

  _PintorPlexo({required this.reloj, required this.intensidad})
    : super(repaint: reloj);

  /// Blanco → celeste → morado → blanco, una vuelta cada 30 segundos.
  static const _ciclo = [
    Color(0xFFF4F4F5),
    Color(0xFF7CC4FF),
    Color(0xFFA78BFA),
    Color(0xFFF4F4F5),
  ];

  static Color _colorEn(double segundos) {
    final t = (segundos / 30 % 1) * (_ciclo.length - 1);
    final i = t.floor();
    return Color.lerp(_ciclo[i], _ciclo[i + 1], t - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = (reloj.lastElapsedDuration?.inMilliseconds ?? 0) / 1000;
    final color = _colorEn(t);
    final k = intensidad.clamp(0.0, 1.0);
    final puntos = _Punto.todos;
    final alcance = size.width * 0.22;
    final lugares = [
      for (final p in puntos)
        Offset(
          size.width * p.x + p.vaiven * math.cos(t * p.ritmo + p.fase),
          size.height * p.y + p.vaiven * math.sin(t * p.ritmo * 0.8 + p.fase),
        ),
    ];

    final linea = Paint()..strokeWidth = 0.7;
    for (var i = 0; i < lugares.length; i++) {
      for (var j = i + 1; j < lugares.length; j++) {
        final distancia = (lugares[i] - lugares[j]).distance;
        if (distancia > alcance) continue;
        final junto = 1 - distancia / alcance;
        final fondo = (puntos[i].z + puntos[j].z) / 2;
        linea.color = color.withValues(alpha: 0.45 * junto * fondo * k);
        canvas.drawLine(lugares[i], lugares[j], linea);
      }
    }

    final brillo = Paint();
    final centro = Paint();
    for (var i = 0; i < lugares.length; i++) {
      final z = puntos[i].z;
      brillo.color = color.withValues(alpha: 0.16 * z * k);
      centro.color = color.withValues(alpha: (0.4 + 0.6 * z) * k);
      canvas
        ..drawCircle(lugares[i], 4.5 * z, brillo)
        ..drawCircle(lugares[i], 1 + 1.6 * z, centro);
    }
  }

  @override
  bool shouldRepaint(_PintorPlexo anterior) =>
      anterior.intensidad != intensidad;
}
