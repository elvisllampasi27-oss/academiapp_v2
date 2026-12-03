import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'colores_app.dart';

/// Cómo ilumina el sol del fondo.
enum EstiloSol {
  /// D: el círculo es negro y la luz sale hacia afuera, lejos.
  halo('D'),

  /// D con rayos: además salen extensiones de distinto largo, como la
  /// corona de un eclipse.
  rayos('Rayos');

  final String nombre;

  const EstiloSol(this.nombre);
}

/// Fondo de la app: negro con un "sol" arriba a la derecha (medio fuera de
/// la pantalla): un círculo negro cuya luz sale por su borde hacia afuera.
/// Es un dibujo quieto: se pinta una vez y se guarda, así que no pesa en
/// gama baja.
class FondoSol extends StatelessWidget {
  final EstiloSol estilo;

  /// Diámetro del sol como fracción del ancho de la pantalla.
  final double tamano;

  const FondoSol({
    super.key,
    this.estilo = EstiloSol.halo,
    this.tamano = 0.4,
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

    _halo(canvas, centro, radio, escala);
    if (estilo == EstiloSol.rayos) _rayos(canvas, centro, radio, escala);
    canvas.drawCircle(centro, radio, Paint()..color = ColoresApp.fondo);
    _bordeInterior(canvas, centro, radio, Offset(2 * escala, 0), 1, 0.9);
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

  /// La luz que sale del borde, sobre todo por la izquierda, y se apaga
  /// lejos.
  void _halo(Canvas canvas, Offset centro, double radio, double e) {
    _brillo(canvas, centro, radio, Offset(-90 * e, 16 * e), 120 * e, 0.08);
    _brillo(canvas, centro, radio, Offset(-60 * e, 10 * e), 80 * e, 0.18);
    _brillo(canvas, centro, radio, Offset(-30 * e, 4 * e), 40 * e, 0.32);
    _brillo(canvas, centro, radio, Offset(-12 * e, 0), 15 * e, 0.55);
    _brillo(canvas, centro, radio, Offset(-3 * e, 0), 3 * e, 0.95);
  }

  /// Extensiones que salen del círculo, cada una de distinto largo y
  /// grosor (siempre las mismas: la semilla es fija). Más brillantes junto
  /// al borde y se apagan hacia la punta.
  void _rayos(Canvas canvas, Offset centro, double radio, double e) {
    final azar = math.Random(7);
    const cantidad = 34;
    final alcance = radio * 1.9;
    final rayos = Path();

    for (var i = 0; i < cantidad; i++) {
      final angulo =
          2 * math.pi * i / cantidad + (azar.nextDouble() - 0.5) * 0.12;
      final suerte = azar.nextDouble();
      final largo = radio * (0.12 + 0.78 * suerte * suerte);
      final abierto = 0.025 + 0.045 * azar.nextDouble();
      final punta = centro + Offset.fromDirection(angulo, radio + largo);
      rayos
        ..moveTo(
          centro.dx + radio * math.cos(angulo - abierto),
          centro.dy + radio * math.sin(angulo - abierto),
        )
        ..lineTo(punta.dx, punta.dy)
        ..lineTo(
          centro.dx + radio * math.cos(angulo + abierto),
          centro.dy + radio * math.sin(angulo + abierto),
        )
        ..close();
    }

    canvas.drawPath(
      rayos,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _blanco.withValues(alpha: 0.75),
            _blanco.withValues(alpha: 0.75),
            _blanco.withValues(alpha: 0),
          ],
          stops: [0, radio / alcance, 1],
        ).createShader(Rect.fromCircle(center: centro, radius: alcance))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * e),
    );
  }

  @override
  bool shouldRepaint(_PintorSol anterior) =>
      anterior.estilo != estilo || anterior.tamano != tamano;
}
