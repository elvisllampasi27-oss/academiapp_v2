import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'colores_app.dart';

/// Cómo ilumina el sol del fondo.
enum EstiloSol {
  /// C: la luz entra al círculo desde su borde izquierdo.
  haciaAdentro('C'),

  /// D: el círculo es negro y la luz sale hacia afuera, lejos.
  haciaAfuera('D');

  final String letra;

  const EstiloSol(this.letra);
}

/// Fondo de la app: negro con un "sol" grande arriba a la derecha (medio
/// fuera de la pantalla) iluminado por su borde izquierdo. Es un dibujo
/// quieto: se pinta una vez y se guarda, así que no pesa en gama baja.
class FondoSol extends StatelessWidget {
  final EstiloSol estilo;

  /// Diámetro del sol como fracción del ancho de la pantalla.
  final double tamano;

  const FondoSol({
    super.key,
    this.estilo = EstiloSol.haciaAfuera,
    this.tamano = 0.7,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PintorSol(estilo, tamano),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _PintorSol extends CustomPainter {
  final EstiloSol estilo;
  final double tamano;

  const _PintorSol(this.estilo, this.tamano);

  static const _blanco = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    // Una fracción del ancho de la pantalla (con tope en pantallas anchas),
    // con su centro afuera, arriba a la derecha.
    final diametro = math.min(size.width * tamano, 540 * tamano);
    final radio = diametro / 2;
    final centro = Offset(
      size.width + diametro * 0.45 - radio,
      -diametro * 0.32 + radio,
    );
    final escala = diametro / 380;

    switch (estilo) {
      case EstiloSol.haciaAdentro:
        _haciaAdentro(canvas, centro, radio, escala);
      case EstiloSol.haciaAfuera:
        _haciaAfuera(canvas, centro, radio, escala);
    }
  }

  /// Brillo de un círculo corrido [corrimiento] y difuminado [sigma].
  void _brillo(
    Canvas canvas,
    Offset centro,
    double radio,
    Offset corrimiento,
    double sigma,
    double alfa,
  ) {
    canvas.drawCircle(
      centro + corrimiento,
      radio,
      Paint()
        ..color = _blanco.withValues(alpha: alfa)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
    );
  }

  /// Luz por dentro del borde: lo que queda del círculo si se le quita el
  /// mismo círculo corrido a la derecha (una media luna fina), difuminado y
  /// recortado adentro.
  void _bordeInterior(
    Canvas canvas,
    Offset centro,
    double radio,
    Offset corrimiento,
    double sigma,
    double alfa,
  ) {
    final disco = Rect.fromCircle(center: centro, radius: radio);
    final corrido = disco.shift(corrimiento);
    // Un rectángulo grande con un hueco del tamaño del círculo corrido
    // (par-impar: lo que se superpone queda vacío). Así funciona igual en
    // la web y en el celular.
    final media = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(disco.inflate(radio))
      ..addOval(corrido);
    final luz = Paint()
      ..color = _blanco.withValues(alpha: alfa)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

    canvas.save();
    canvas.clipPath(Path()..addOval(disco));
    canvas.drawPath(media, luz);
    canvas.restore();
  }

  void _haciaAdentro(Canvas canvas, Offset centro, double radio, double e) {
    _brillo(canvas, centro, radio, Offset(-14 * e, 4 * e), 22 * e, 0.22);
    _brillo(canvas, centro, radio, Offset(-30 * e, 10 * e), 60 * e, 0.10);
    canvas.drawCircle(
      centro,
      radio,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.36, -0.16),
          colors: [
            ColoresApp.fondo,
            ColoresApp.fondo,
            Color(0xFF161616),
            Color(0xFF3A3A3A),
            Color(0xFF8A8A8A),
          ],
          stops: [0, 0.52, 0.70, 0.86, 0.96],
        ).createShader(Rect.fromCircle(center: centro, radius: radio)),
    );
    _bordeInterior(canvas, centro, radio, Offset(14 * e, 6 * e), 8 * e, 0.95);
    _bordeInterior(canvas, centro, radio, Offset(34 * e, 10 * e), 25 * e, 0.4);
  }

  void _haciaAfuera(Canvas canvas, Offset centro, double radio, double e) {
    _brillo(canvas, centro, radio, Offset(-90 * e, 16 * e), 120 * e, 0.08);
    _brillo(canvas, centro, radio, Offset(-60 * e, 10 * e), 80 * e, 0.18);
    _brillo(canvas, centro, radio, Offset(-30 * e, 4 * e), 40 * e, 0.32);
    _brillo(canvas, centro, radio, Offset(-12 * e, 0), 15 * e, 0.55);
    _brillo(canvas, centro, radio, Offset(-3 * e, 0), 3 * e, 0.95);
    canvas.drawCircle(centro, radio, Paint()..color = ColoresApp.fondo);
    _bordeInterior(canvas, centro, radio, Offset(2 * e, 0), 1, 0.9);
  }

  @override
  bool shouldRepaint(_PintorSol anterior) =>
      anterior.estilo != estilo || anterior.tamano != tamano;
}
