import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Forma de la red de puntos del fondo.
enum FormaPlexo {
  /// Puntos por toda la pantalla, unos más cerca y otros más lejos.
  dispersa,

  /// El Amaru, la serpiente-dragón de los Andes: un cuerpo que ondula en S
  /// de abajo a la izquierda hasta arriba a la derecha, con crestas en el
  /// lomo, cuernos y bigotes. Diseño propio.
  amaru,
}

/// Fondo de red (plexo): puntos que flotan despacio y se unen con líneas
/// cuando están cerca. Al cambiar [color], la red pasa de un color al otro
/// (transmuta). Un solo reloj y un solo pintor; con "reducir animaciones"
/// se queda quieto.
class FondoPlexo extends StatefulWidget {
  final FormaPlexo forma;
  final Color color;

  const FondoPlexo({
    super.key,
    this.forma = FormaPlexo.amaru,
    this.color = const Color(0xFF60A5FA),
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

  static const _transmutar = Duration(milliseconds: 700);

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
    final puntos = _Punto.de(widget.forma);
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: widget.color),
          duration: sinAnimaciones(context) ? Duration.zero : _transmutar,
          builder: (context, color, _) => CustomPaint(
            size: Size.infinite,
            painter: _PintorPlexo(
              reloj: _reloj,
              puntos: puntos,
              forma: widget.forma,
              color: color ?? widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

/// Qué parte del dibujo es cada punto.
enum _Parte { libre, cuerpo, cresta, cabeza, cuerno, bigote }

/// Un punto de la red: dónde va en su parte ([s] y [u]), su profundidad
/// ([z]: los cercanos brillan más) y cómo flota.
class _Punto {
  final _Parte parte;
  final double s;
  final double u;
  final double z;
  final double vaiven;
  final double ritmo;
  final double fase;

  const _Punto(
    this.parte,
    this.s,
    this.u,
    this.z,
    this.vaiven,
    this.ritmo,
    this.fase,
  );

  static final _guardados = <FormaPlexo, List<_Punto>>{};

  /// Siempre los mismos puntos para cada forma (semilla fija).
  static List<_Punto> de(FormaPlexo forma) =>
      _guardados.putIfAbsent(forma, () => _crear(forma));

  static List<_Punto> _crear(FormaPlexo forma) {
    final azar = math.Random(forma.index + 4);
    final puntos = <_Punto>[];

    double entre(double a, double b) => a + (b - a) * azar.nextDouble();

    void agregar(_Parte parte, double s, double u, double z) {
      final vaiven = entre(2, 6);
      final ritmo = entre(0.2, 0.5);
      final fase = entre(0, 2 * math.pi);
      puntos.add(_Punto(parte, s, u, z, vaiven, ritmo, fase));
    }

    if (forma == FormaPlexo.dispersa) {
      for (var i = 0; i < 55; i++) {
        final x = azar.nextDouble();
        final y = azar.nextDouble();
        agregar(_Parte.libre, x, y, entre(0.35, 1));
      }
      return puntos;
    }

    // Cuerpo: repartido parejo de la cola (0) al cuello (0.88).
    const cuerpo = 160;
    for (var i = 0; i < cuerpo; i++) {
      final s = (i + azar.nextDouble()) / cuerpo * 0.88;
      agregar(_Parte.cuerpo, s, entre(-1, 1), entre(0.4, 1));
    }
    // Crestas a lo largo del lomo.
    for (var k = 0; k < 12; k++) {
      agregar(_Parte.cresta, 0.08 + k * 0.065, 1, 0.9);
    }
    // Cabeza: un rombo alargado con el hocico hacia adelante.
    for (final (a, b) in _cabeza) {
      agregar(_Parte.cabeza, a, b, 1);
    }
    // Dos cuernos hacia atrás y dos bigotes hacia adelante.
    for (var k = 1; k <= 6; k++) {
      agregar(_Parte.cuerno, k / 6, -1, 0.9);
      agregar(_Parte.cuerno, k / 6, -0.6, 0.9);
    }
    for (var k = 1; k <= 8; k++) {
      agregar(_Parte.bigote, k / 8, 1, 0.7);
      agregar(_Parte.bigote, k / 8, -1, 0.7);
    }
    return puntos;
  }

  /// Puntos de la cabeza: (hacia adelante, hacia el costado), en largos de
  /// cabeza.
  static const _cabeza = [
    (0.0, 0.0),
    (0.5, 0.25),
    (0.5, -0.25),
    (1.0, 0.18),
    (1.0, -0.12),
    (1.45, 0.05),
    (0.25, 0.0),
    (0.75, 0.05),
    (0.2, 0.3),
    (0.2, -0.3),
    (1.2, -0.05),
    (0.9, 0.3),
  ];
}

class _PintorPlexo extends CustomPainter {
  final AnimationController reloj;
  final List<_Punto> puntos;
  final FormaPlexo forma;
  final Color color;

  _PintorPlexo({
    required this.reloj,
    required this.puntos,
    required this.forma,
    required this.color,
  }) : super(repaint: reloj);

  /// Cola (abajo a la izquierda) y cuello (arriba a la derecha), en
  /// fracciones de la pantalla.
  static const _cola = Offset(0.12, 0.90);
  static const _cuello = Offset(0.80, 0.20);

  Size _tamano = Size.zero;
  double _t = 0;

  /// Punto de la columna en [s] (0 a 1): sigue la recta de la cola al
  /// cuello y se aparta de ella en una onda que avanza (así serpentea).
  Offset _columna(double s) {
    final w = _tamano.width;
    final h = _tamano.height;
    final recta = Offset(
      (_cola.dx + (_cuello.dx - _cola.dx) * s) * w,
      (_cola.dy + (_cuello.dy - _cola.dy) * s) * h,
    );
    final direccion = Offset(
      (_cuello.dx - _cola.dx) * w,
      (_cuello.dy - _cola.dy) * h,
    );
    final normal = Offset(-direccion.dy, direccion.dx) / direccion.distance;
    final alto = math.sin(math.pi * math.min(1.0, s * 1.1));
    final amplitud = 0.16 * w * math.pow(alto, 0.6).toDouble();
    final onda = math.sin(2 * math.pi * 1.5 * s - 0.6 * _t);
    return recta + normal * (amplitud * onda);
  }

  /// Punto, adelante y costado (unitarios) de la columna en [s].
  (Offset, Offset, Offset) _marco(double s) {
    final punto = _columna(s);
    final antes = _columna(math.max(0.0, s - 0.005));
    final despues = _columna(math.min(1.0, s + 0.005));
    final paso = despues - antes;
    final adelante = paso / paso.distance;
    return (punto, adelante, Offset(-adelante.dy, adelante.dx));
  }

  double _grosor(double s) {
    final cuerpo = math.sin(math.pi * math.min(s / 0.88, 1.0));
    return _tamano.width * (0.014 + 0.07 * math.pow(cuerpo, 0.8).toDouble());
  }

  Offset _dondeEsta(_Punto p) {
    final vaiven = Offset(
      p.vaiven * math.cos(_t * p.ritmo + p.fase),
      p.vaiven * math.sin(_t * p.ritmo * 0.8 + p.fase),
    );
    switch (p.parte) {
      case _Parte.libre:
        final base = Offset(_tamano.width * p.s, _tamano.height * p.u);
        return base + vaiven * 2.5;
      case _Parte.cuerpo:
      case _Parte.cresta:
        final (punto, _, costado) = _marco(p.s);
        final cresta = p.parte == _Parte.cresta;
        final lado = cresta ? 1 + 0.25 * math.sin(p.s * 80) : p.u;
        final ancho = _grosor(p.s) * (cresta ? 1.35 : 1);
        return punto + costado * (lado * ancho) + vaiven;
      case _Parte.cabeza:
      case _Parte.cuerno:
      case _Parte.bigote:
        return _enLaCabeza(p, vaiven);
    }
  }

  Offset _enLaCabeza(_Punto p, Offset vaiven) {
    final (cuello, adelante, costado) = _marco(0.88);
    final largo = 0.12 * _tamano.width;
    if (p.parte == _Parte.cabeza) {
      final lugar = adelante * (p.s * largo) + costado * (p.u * largo);
      return cuello + lugar + vaiven * 0.3;
    }
    if (p.parte == _Parte.cuerno) {
      final angulo = p.u * 0.9;
      final atras = adelante * -math.cos(angulo);
      final arriba = costado * (-1.2 * math.sin(angulo));
      final base = cuello + costado * (0.25 * largo);
      return base + (atras + arriba) * (1.6 * largo * p.s);
    }
    // Bigote: sale del hocico y ondula.
    final hocico = cuello + adelante * (1.3 * largo);
    final ondea = 0.35 * largo * math.sin(6 * p.s - 1.5 * _t) * p.s;
    final abre = p.u * 0.7 * largo * p.s;
    final avance = adelante * (1.4 * largo * p.s);
    return hocico + avance + costado * (abre + ondea);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _tamano = size;
    _t = (reloj.lastElapsedDuration?.inMilliseconds ?? 0) / 1000;
    final cerca = forma == FormaPlexo.dispersa ? 0.22 : 0.085;
    final alcance = size.width * cerca;
    final lugares = [for (final p in puntos) _dondeEsta(p)];

    final linea = Paint()..strokeWidth = 0.7;
    for (var i = 0; i < lugares.length; i++) {
      for (var j = i + 1; j < lugares.length; j++) {
        final distancia = (lugares[i] - lugares[j]).distance;
        if (distancia > alcance) continue;
        final junto = 1 - distancia / alcance;
        final fondo = (puntos[i].z + puntos[j].z) / 2;
        linea.color = color.withValues(alpha: 0.5 * junto * fondo);
        canvas.drawLine(lugares[i], lugares[j], linea);
      }
    }

    final brillo = Paint();
    final centro = Paint();
    for (var i = 0; i < lugares.length; i++) {
      final z = puntos[i].z;
      brillo.color = color.withValues(alpha: 0.16 * z);
      centro.color = color.withValues(alpha: 0.4 + 0.6 * z);
      canvas
        ..drawCircle(lugares[i], 4 * z, brillo)
        ..drawCircle(lugares[i], 1 + 1.4 * z, centro);
    }
  }

  @override
  bool shouldRepaint(_PintorPlexo anterior) =>
      anterior.forma != forma || anterior.color != color;
}
