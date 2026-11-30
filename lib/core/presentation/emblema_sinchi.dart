import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart' show sinAnimaciones;
import 'colores_app.dart';

/// Emblema del tutor: el rostro del puma de Sinchi al centro y una esfera de
/// puntos celestes (repartidos con la espiral de Fibonacci) que gira
/// alrededor.
///
/// Se ve en un solo lugar a la vez: en el botón "Resolver dudas" y, con el
/// chat abierto, en su encabezado (la ventana sale de él y vuelve a él).
/// Es la cara de la voz: en reposo está quieto; mientras [hablando], la
/// esfera gira, y cada vez que cambia [palabras] (una palabra dicha) los
/// puntos laten.
///
/// Si el sistema pide reducir animaciones, queda quieto siempre.
class EmblemaSinchi extends StatefulWidget {
  static const rutaRostro = 'assets/puma/rostro.webp';

  final double tamano;
  final bool hablando;
  final int palabras;

  const EmblemaSinchi({
    super.key,
    this.tamano = 44,
    this.hablando = false,
    this.palabras = 0,
  });

  /// Proporción del rostro respecto del emblema (el resto es la esfera).
  static const proporcionRostro = 0.66;

  @override
  State<EmblemaSinchi> createState() => _EmblemaSinchiState();
}

class _EmblemaSinchiState extends State<EmblemaSinchi>
    with TickerProviderStateMixin {
  /// Vuelta completa de la esfera mientras habla.
  static const _vuelta = Duration(seconds: 3);

  late final AnimationController _giro = AnimationController(
    vsync: this,
    duration: _vuelta,
  );
  late final AnimationController _latido = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  /// Ángulo acumulado: al callar y volver a hablar sigue desde donde quedó.
  double _angulo = 0.6;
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
    _angulo =
        (_angulo + 2 * math.pi * paso.inMicroseconds / _vuelta.inMicroseconds) %
        (2 * math.pi);
  }

  /// Gira solo mientras habla (y si se permiten animaciones).
  void _ajustarGiro() {
    if (widget.hablando && !_quieto) {
      if (!_giro.isAnimating) {
        _anterior = null;
        _giro.repeat();
      }
    } else {
      _giro.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = sinAnimaciones(context);
    _ajustarGiro();
  }

  @override
  void didUpdateWidget(EmblemaSinchi viejo) {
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
    final tamano = widget.tamano;
    final rostro = tamano * EmblemaSinchi.proporcionRostro;
    final animacion = Listenable.merge([_giro, _latido]);

    PintorEsferaFibonacci pintor({required bool adelante}) =>
        PintorEsferaFibonacci(
          repintar: animacion,
          angulo: () => _angulo,
          pulso: () => _pulso,
          adelante: adelante,
          radioRostro: rostro / 2,
        );

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: tamano,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ColoresApp.fondo,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: pintor(adelante: false)),
              ),
              ClipOval(
                child: SizedBox.square(
                  dimension: rostro,
                  child: const ColoredBox(
                    color: ColoresApp.fondo,
                    child: Image(
                      image: AssetImage(EmblemaSinchi.rutaRostro),
                      fit: BoxFit.cover,
                      alignment: Alignment(0, 0.1),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: pintor(adelante: true)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dibuja la mitad de atrás o la de adelante de la esfera de puntos. Los de
/// adelante que caerían sobre el rostro no se dibujan, para no taparlo.
class PintorEsferaFibonacci extends CustomPainter {
  final double Function() angulo;
  final double Function() pulso;
  final bool adelante;
  final double radioRostro;
  final int puntos;

  PintorEsferaFibonacci({
    required Listenable repintar,
    required this.angulo,
    required this.pulso,
    required this.adelante,
    required this.radioRostro,
    this.puntos = 120,
  }) : super(repaint: repintar);

  static final _anguloDorado = math.pi * (3 - math.sqrt(5));

  /// Leve inclinación hacia el frente (como el logo del panel).
  static final _cosI = math.cos(0.38);
  static final _senI = math.sin(0.38);

  /// Posiciones (profundidad, x, y) en una esfera de radio 1 girada [a].
  static List<(double, double, double)> esfera(int puntos, double a) {
    final cosA = math.cos(a), senA = math.sin(a);
    final lista = <(double, double, double)>[];
    for (var i = 0; i < puntos; i++) {
      final y = 1 - 2 * i / (puntos - 1);
      final r = math.sqrt(math.max(0, 1 - y * y));
      final theta = _anguloDorado * i;
      final x = math.cos(theta) * r;
      final z = math.sin(theta) * r;
      // Giro sobre el eje vertical y luego la inclinación.
      final x1 = x * cosA + z * senA;
      final z1 = -x * senA + z * cosA;
      final y2 = y * _cosI - z1 * _senI;
      final z2 = y * _senI + z1 * _cosI;
      lista.add((z2, x1, y2));
    }
    return lista;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final lado = size.shortestSide;
    final p = pulso();
    final radio = (lado / 2 - lado * 0.05) * (1 + 0.05 * p);
    final pincel = Paint();

    final lista = esfera(puntos, angulo())
      ..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (z, x, y) in lista) {
      if ((z >= 0) != adelante) continue;
      final posicion = centro + Offset(x * radio, y * radio);
      if (adelante && (posicion - centro).distance < radioRostro * 0.93) {
        continue;
      }
      final t = (z + 1) / 2; // 0 atrás, 1 adelante
      final frente = Color.lerp(ColoresApp.celeste, Colors.white, p * 0.6)!;
      pincel.color = Color.lerp(
        ColoresApp.celeste,
        frente,
        t,
      )!.withValues(alpha: 0.2 + 0.8 * t);
      canvas.drawCircle(
        posicion,
        lado * (0.012 + 0.026 * t) * (1 + 0.45 * p),
        pincel,
      );
    }
  }

  @override
  bool shouldRepaint(PintorEsferaFibonacci old) =>
      old.adelante != adelante ||
      old.radioRostro != radioRostro ||
      old.puntos != puntos;
}
