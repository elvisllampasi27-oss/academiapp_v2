import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Fondo de la app: manchas grandes y suaves del color de la sección (una
/// aurora), sin desenfoque: son tres degradados ya calculados, así que no
/// pesan ni en un celular de gama baja. Al cambiar de sección el color pasa
/// suave de uno a otro.
///
/// Con [burbujas] aparecen y se desvanecen unos círculos lentos (solo en
/// Inicio). Con "reducir animaciones" del teléfono no se mueven.
class FondoAurora extends StatelessWidget {
  final Color color;
  final bool burbujas;

  const FondoAurora({super.key, required this.color, this.burbujas = false});

  static const _duracion = Duration(milliseconds: 450);

  @override
  Widget build(BuildContext context) {
    final quieto = sinAnimaciones(context);

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: quieto ? Duration.zero : _duracion,
      curve: Curves.easeOut,
      builder: (context, actual, _) {
        final c = actual ?? color;
        return Stack(
          fit: StackFit.expand,
          children: [
            _Mancha(
              centro: const Alignment(-0.7, -1.05),
              radio: 1.1,
              color: c.withValues(alpha: 0.19),
            ),
            _Mancha(
              centro: const Alignment(1.1, -0.15),
              radio: 0.85,
              color: c.withValues(alpha: 0.11),
            ),
            _Mancha(
              centro: const Alignment(-0.4, 1.1),
              radio: 1.2,
              color: c.withValues(alpha: 0.09),
            ),
            if (burbujas && !quieto) _Burbujas(color: c),
          ],
        );
      },
    );
  }
}

class _Mancha extends StatelessWidget {
  final Alignment centro;
  final double radio;
  final Color color;

  const _Mancha({
    required this.centro,
    required this.radio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: centro,
          radius: radio,
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// Círculos que aparecen, crecen un poco y se desvanecen, cada uno a su
/// tiempo. Un solo reloj y un solo pintor para todos.
class _Burbujas extends StatefulWidget {
  final Color color;

  const _Burbujas({required this.color});

  @override
  State<_Burbujas> createState() => _BurbujasState();
}

class _BurbujasState extends State<_Burbujas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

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
          painter: _PintorBurbujas(reloj: _reloj, color: widget.color),
        ),
      ),
    );
  }
}

class _PintorBurbujas extends CustomPainter {
  final Animation<double> reloj;
  final Color color;

  _PintorBurbujas({required this.reloj, required this.color})
    : super(repaint: reloj);

  /// (x, y, diámetro, desfase): x e y en fracción de la pantalla.
  static const _burbujas = [
    (0.12, 0.18, 70.0, 0.0),
    (0.80, 0.36, 46.0, 0.27),
    (0.66, 0.11, 30.0, 0.52),
    (0.16, 0.62, 54.0, 0.36),
    (0.84, 0.72, 36.0, 0.68),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final borde = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final relleno = Paint();

    for (final (x, y, diametro, desfase) in _burbujas) {
      // Cada una hace su ciclo en la mitad del tiempo total y descansa la
      // otra mitad (no todas a la vez).
      final t = (reloj.value + desfase) % 1.0;
      if (t > 0.5) continue;
      final onda = math.sin(t * 2 * math.pi);
      final escala = 0.6 + 0.4 * onda;
      final centro = Offset(x * size.width, y * size.height);
      final radio = diametro / 2 * escala;

      relleno.color = color.withValues(alpha: 0.06 * onda);
      borde.color = color.withValues(alpha: 0.33 * onda);
      canvas.drawCircle(centro, radio, relleno);
      canvas.drawCircle(centro, radio, borde);
    }
  }

  @override
  bool shouldRepaint(_PintorBurbujas anterior) => anterior.color != color;
}
