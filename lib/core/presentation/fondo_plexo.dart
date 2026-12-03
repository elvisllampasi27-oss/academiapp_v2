import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Forma de la red de puntos del fondo.
enum FormaPlexo {
  /// Una franja que ondula de lado a lado.
  ola,

  /// Un racimo de puntos a la derecha, que se apaga hacia la izquierda.
  nube,

  /// Puntos por toda la pantalla, unos más cerca y otros más lejos.
  dispersa,
}

/// Color de la red.
enum ColorPlexo {
  blanco('Blanco'),
  azul('Azul'),

  /// Pasa despacio de celeste a turquesa y a lila, y vuelve.
  animado('Animado');

  final String nombre;

  const ColorPlexo(this.nombre);
}

/// Fondo de red (plexo): puntos que flotan despacio y se unen con líneas
/// cuando están cerca. Un solo reloj y un solo pintor; con "reducir
/// animaciones" se queda quieto.
class FondoPlexo extends StatefulWidget {
  final FormaPlexo forma;
  final ColorPlexo color;

  const FondoPlexo({
    super.key,
    this.forma = FormaPlexo.ola,
    this.color = ColorPlexo.animado,
  });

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
          painter: _PintorPlexo(
            reloj: _reloj,
            puntos: _Punto.de(widget.forma),
            forma: widget.forma,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

/// Un punto de la red: su lugar base (0 a 1), su profundidad y cómo flota.
class _Punto {
  final double x;
  final double y;
  final double z;
  final double vaiven;
  final double ritmo;
  final double fase;

  const _Punto(this.x, this.y, this.z, this.vaiven, this.ritmo, this.fase);

  static final _guardados = <FormaPlexo, List<_Punto>>{};

  /// Siempre los mismos puntos para cada forma (semilla fija).
  static List<_Punto> de(FormaPlexo forma) =>
      _guardados.putIfAbsent(forma, () => _crear(forma));

  static List<_Punto> _crear(FormaPlexo forma) {
    final azar = math.Random(forma.index + 3);
    double normal() {
      // Suma de tres al azar: se juntan al centro (casi una campana).
      return (azar.nextDouble() + azar.nextDouble() + azar.nextDouble()) / 3;
    }

    final cantidad = switch (forma) {
      FormaPlexo.ola => 70,
      FormaPlexo.nube => 80,
      FormaPlexo.dispersa => 55,
    };
    final enNube = forma == FormaPlexo.nube;
    final puntos = <_Punto>[];
    for (var i = 0; i < cantidad; i++) {
      final x = enNube ? 0.35 + 0.95 * normal() : azar.nextDouble();
      final y = enNube ? 0.1 + 0.7 * normal() : azar.nextDouble();
      final z = 0.35 + 0.65 * azar.nextDouble();
      final vaiven = 4 + 10 * azar.nextDouble();
      final ritmo = 0.15 + 0.35 * azar.nextDouble();
      final fase = 2 * math.pi * azar.nextDouble();
      puntos.add(_Punto(x, y, z, vaiven, ritmo, fase));
    }
    return puntos;
  }
}

class _PintorPlexo extends CustomPainter {
  final AnimationController reloj;
  final List<_Punto> puntos;
  final FormaPlexo forma;
  final ColorPlexo color;

  _PintorPlexo({
    required this.reloj,
    required this.puntos,
    required this.forma,
    required this.color,
  }) : super(repaint: reloj);

  static const _celeste = Color(0xFF6CC6FF);
  static const _ciclo = [
    Color(0xFF6CC6FF),
    Color(0xFF5EEAD4),
    Color(0xFFA78BFA),
    Color(0xFF6CC6FF),
  ];

  Color _tono(double segundos) => switch (color) {
    ColorPlexo.blanco => const Color(0xFFE6F0FF),
    ColorPlexo.azul => _celeste,
    ColorPlexo.animado => _enCiclo(segundos / 16),
  };

  static Color _enCiclo(double vueltas) {
    final t = (vueltas % 1) * (_ciclo.length - 1);
    final i = t.floor();
    return Color.lerp(_ciclo[i], _ciclo[i + 1], t - i)!;
  }

  Offset _dondeEsta(_Punto p, Size size, double t) {
    final vaiven = Offset(
      p.vaiven * math.cos(t * p.ritmo + p.fase),
      p.vaiven * math.sin(t * p.ritmo * 0.8 + p.fase),
    );
    final w = size.width;
    final h = size.height;
    if (forma != FormaPlexo.ola) return Offset(w * p.x, h * p.y) + vaiven;

    // Franja que ondula: la onda avanza despacio.
    final onda = math.sin(p.x * 2 * math.pi * 1.1 + t * 0.25);
    final base = Offset(
      w * (1.2 * p.x - 0.1),
      h * (0.42 + 0.12 * onda + (p.y - 0.5) * 0.18),
    );
    return base + vaiven;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = (reloj.lastElapsedDuration?.inMilliseconds ?? 0) / 1000;
    final tono = _tono(t);
    final alcance = size.width * (forma == FormaPlexo.dispersa ? 0.22 : 0.17);
    final lugares = [for (final p in puntos) _dondeEsta(p, size, t)];

    final linea = Paint()..strokeWidth = 0.7;
    for (var i = 0; i < lugares.length; i++) {
      for (var j = i + 1; j < lugares.length; j++) {
        final distancia = (lugares[i] - lugares[j]).distance;
        if (distancia > alcance) continue;
        final cerca = 1 - distancia / alcance;
        final fondo = (puntos[i].z + puntos[j].z) / 2;
        linea.color = tono.withValues(alpha: 0.45 * cerca * fondo);
        canvas.drawLine(lugares[i], lugares[j], linea);
      }
    }

    final brillo = Paint();
    final centro = Paint();
    for (var i = 0; i < lugares.length; i++) {
      final z = puntos[i].z;
      brillo.color = tono.withValues(alpha: 0.16 * z);
      centro.color = tono.withValues(alpha: 0.4 + 0.6 * z);
      canvas
        ..drawCircle(lugares[i], 4.5 * z, brillo)
        ..drawCircle(lugares[i], 1 + 1.6 * z, centro);
    }
  }

  @override
  bool shouldRepaint(_PintorPlexo anterior) =>
      anterior.forma != forma || anterior.color != color;
}
