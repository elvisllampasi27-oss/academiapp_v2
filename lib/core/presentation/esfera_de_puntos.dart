import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart' show sinAnimaciones;

/// Esfera de puntos que gira despacio, como un GIF: los puntos se reparten
/// con la espiral de Fibonacci y los de adelante se ven más grandes y
/// fuertes. Es el logo del panel y el ícono del tutor ("Resolver dudas").
///
/// Para el tutor es la cara de la voz: mientras [hablando] se queda quieta
/// y cada vez que cambia [palabras] (una palabra dicha) los puntos laten.
/// Al callar vuelve a girar desde donde quedó.
///
/// Si el sistema pide reducir animaciones, queda quieta.
class EsferaDePuntos extends StatefulWidget {
  final double tamano;
  final int puntos;

  /// Color de los puntos de atrás y de los de adelante.
  final Color atras;
  final Color adelante;

  final bool hablando;
  final int palabras;

  const EsferaDePuntos({
    super.key,
    required this.atras,
    required this.adelante,
    this.tamano = 36,
    this.puntos = 110,
    this.hablando = false,
    this.palabras = 0,
  });

  /// Dorado del panel, para fondos oscuros.
  static const oroAtras = Color(0xFFD98A3D);
  static const oroAdelante = Color(0xFFF2C487);

  /// Dorado más oscuro para fondos claros (la gota blanca del menú): el
  /// dorado del panel se pierde sobre el blanco.
  static const oroAtrasEnClaro = Color(0xFFE0A450);
  static const oroAdelanteEnClaro = Color(0xFFB86E1E);

  /// Lo que tarda una vuelta completa.
  static const vuelta = Duration(seconds: 9);

  @override
  State<EsferaDePuntos> createState() => _EsferaDePuntosState();
}

class _EsferaDePuntosState extends State<EsferaDePuntos>
    with TickerProviderStateMixin {
  late final AnimationController _giro = AnimationController(
    vsync: this,
    duration: EsferaDePuntos.vuelta,
  );
  late final AnimationController _latido = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  /// Ángulo acumulado: al volver a girar sigue desde donde quedó.
  double _angulo = 0;
  Duration? _anterior;
  bool _quieto = false;

  @override
  void initState() {
    super.initState();
    _giro.addListener(_avanzar);
  }

  void _avanzar() {
    final ahora = _giro.lastElapsedDuration;
    if (ahora == null) return;
    final paso = _anterior == null || ahora < _anterior!
        ? Duration.zero
        : ahora - _anterior!;
    _anterior = ahora;
    final vuelta = EsferaDePuntos.vuelta.inMicroseconds;
    final giro = 2 * math.pi * paso.inMicroseconds / vuelta;
    _angulo = (_angulo + giro) % (2 * math.pi);
  }

  /// Gira en reposo; mientras habla se queda quieta (solo late).
  void _ajustarGiro() {
    if (_quieto || widget.hablando) {
      _giro.stop();
    } else if (!_giro.isAnimating) {
      _anterior = null;
      _giro.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = sinAnimaciones(context);
    _ajustarGiro();
  }

  @override
  void didUpdateWidget(EsferaDePuntos viejo) {
    super.didUpdateWidget(viejo);
    _ajustarGiro();
    if (widget.palabras != viejo.palabras && !_quieto) {
      _latido.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _giro.dispose();
    _latido.dispose();
    super.dispose();
  }

  /// 0 → 1 → 0 durante el latido.
  double get _pulso {
    final t = _latido.value;
    if (t == 0 || t == 1) return 0;
    return math.sin(t * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.tamano,
          child: CustomPaint(
            painter: PintorEsferaDePuntos(
              repintar: Listenable.merge([_giro, _latido]),
              angulo: () => _angulo,
              pulso: () => _pulso,
              puntos: widget.puntos,
              atras: widget.atras,
              adelante: widget.adelante,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dibuja la esfera: primero los puntos de atrás, para que los de adelante
/// queden encima.
class PintorEsferaDePuntos extends CustomPainter {
  final double Function() angulo;

  /// Latido (0 a 1): los puntos crecen y se aclaran un instante.
  final double Function() pulso;
  final int puntos;
  final Color atras;
  final Color adelante;

  PintorEsferaDePuntos({
    required Listenable repintar,
    required this.angulo,
    required this.pulso,
    required this.puntos,
    required this.atras,
    required this.adelante,
  }) : super(repaint: repintar);

  static final _anguloDorado = math.pi * (3 - math.sqrt(5));

  /// Leve inclinación hacia el frente.
  static final _cosI = math.cos(0.38);
  static final _senI = math.sin(0.38);

  /// Posiciones (profundidad, x, y) de [puntos] puntos sobre una esfera de
  /// radio 1 girada [a] sobre su eje vertical, de atrás hacia adelante.
  static List<(double, double, double)> esfera(int puntos, double a) {
    final cosA = math.cos(a), senA = math.sin(a);
    final lista = <(double, double, double)>[];
    for (var i = 0; i < puntos; i++) {
      final y = 1 - 2 * i / (puntos - 1);
      final r = math.sqrt(math.max(0, 1 - y * y));
      final theta = _anguloDorado * i;
      final x = math.cos(theta) * r;
      final z = math.sin(theta) * r;
      final x1 = x * cosA + z * senA;
      final z1 = -x * senA + z * cosA;
      lista.add((y * _senI + z1 * _cosI, x1, y * _cosI - z1 * _senI));
    }
    return lista..sort((p, q) => p.$1.compareTo(q.$1));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final lado = size.shortestSide;
    final p = pulso();
    final radio = (lado / 2 - 1.5) * (1 + 0.05 * p);
    final pincel = Paint();

    for (final (z, x, y) in esfera(puntos, angulo())) {
      final t = (z + 1) / 2; // 0 atrás, 1 adelante
      var color = Color.lerp(atras, adelante, t)!;
      if (p > 0) color = Color.lerp(color, Colors.white, 0.6 * p * t)!;
      pincel.color = color.withValues(alpha: 0.18 + 0.82 * t);
      canvas.drawCircle(
        centro + Offset(x, y) * radio,
        lado * (0.012 + 0.028 * t) * (1 + 0.45 * p),
        pincel,
      );
    }
  }

  @override
  bool shouldRepaint(PintorEsferaDePuntos old) =>
      old.puntos != puntos || old.atras != atras || old.adelante != adelante;
}
