import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Movimiento suave del fondo, en blanco y negro, detrás del sol.
enum AnimacionFondo {
  ninguna('Nada'),

  /// Manchas grises grandes que flotan y se funden despacio, como tinta
  /// en agua.
  liquido('Líquido'),

  /// Puntos que titilan y se desplazan muy lento.
  estrellas('Estrellas');

  final String nombre;

  const AnimacionFondo(this.nombre);
}

/// El fondo animado elegido. [tamano] (0 a 1) agranda las manchas o las
/// estrellas. Un solo reloj y un solo pintor; con "reducir animaciones"
/// se queda quieto.
class FondoAnimado extends StatefulWidget {
  final AnimacionFondo tipo;
  final double tamano;

  const FondoAnimado({super.key, required this.tipo, this.tamano = 0.6});

  @override
  State<FondoAnimado> createState() => _FondoAnimadoState();
}

class _FondoAnimadoState extends State<FondoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustar();
  }

  @override
  void didUpdateWidget(FondoAnimado anterior) {
    super.didUpdateWidget(anterior);
    _ajustar();
  }

  void _ajustar() {
    final mover =
        widget.tipo != AnimacionFondo.ninguna && !sinAnimaciones(context);
    if (mover && !_reloj.isAnimating) {
      _reloj.repeat();
    } else if (!mover) {
      _reloj.stop();
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tipo == AnimacionFondo.ninguna) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: widget.tipo == AnimacionFondo.liquido
              ? _PintorLiquido(_reloj, widget.tamano)
              : _PintorEstrellas(_reloj, widget.tamano),
        ),
      ),
    );
  }
}

class _PintorLiquido extends CustomPainter {
  final Animation<double> reloj;
  final double tamano;

  _PintorLiquido(this.reloj, this.tamano) : super(repaint: reloj);

  /// (x, y, radio, velocidad, desfase): posición y radio en fracción del
  /// ancho de la pantalla.
  static const _manchas = [
    (0.20, 0.30, 0.55, 1.0, 0.0),
    (0.80, 0.55, 0.45, 2.0, 0.3),
    (0.35, 0.80, 0.60, 1.0, 0.6),
    (0.70, 0.95, 0.40, 3.0, 0.15),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width;
    final t = reloj.value * 2 * math.pi;
    final pintura = Paint();

    for (final (x, y, r, velocidad, desfase) in _manchas) {
      final fase = t * velocidad + desfase * 2 * math.pi;
      final centro = Offset(
        ancho * (x + 0.12 * math.sin(fase)),
        size.height * y + ancho * 0.15 * math.cos(fase * 0.8),
      );
      final radio = ancho * r * (0.4 + tamano) * (1 + 0.12 * math.sin(fase));
      pintura.shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.09),
          Colors.white.withValues(alpha: 0.04),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: centro, radius: radio));
      canvas.drawCircle(centro, radio, pintura);
    }
  }

  @override
  bool shouldRepaint(_PintorLiquido anterior) => anterior.tamano != tamano;
}

class _PintorEstrellas extends CustomPainter {
  final Animation<double> reloj;
  final double tamano;

  _PintorEstrellas(this.reloj, this.tamano) : super(repaint: reloj);

  /// Siempre las mismas estrellas (semilla fija): (x, y, brillo, ritmo).
  static final _estrellas = () {
    final azar = math.Random(11);
    return [
      for (var i = 0; i < 46; i++)
        (
          azar.nextDouble(),
          azar.nextDouble(),
          azar.nextDouble(),
          1 + azar.nextInt(4),
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = reloj.value;
    final pintura = Paint();

    for (final (x, y, brillo, ritmo) in _estrellas) {
      // Suben muy despacio y vuelven a entrar por abajo.
      final alto = (y - t * 0.08) % 1.0;
      final luz = 0.5 + 0.5 * math.sin((t * ritmo + brillo) * 2 * math.pi);
      final radio = (0.6 + 1.6 * brillo) * (0.5 + tamano);
      pintura.color = Colors.white.withValues(
        alpha: (0.15 + 0.55 * brillo) * (0.35 + 0.65 * luz),
      );
      canvas.drawCircle(
        Offset(x * size.width, alto * size.height),
        radio,
        pintura,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorEstrellas anterior) => anterior.tamano != tamano;
}
