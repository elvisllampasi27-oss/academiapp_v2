import 'dart:math' as math;

import 'package:academiapp_v2/core/presentation/esfera_de_puntos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _esfera({bool hablando = false, int palabras = 0}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: EsferaDePuntos(
        atras: EsferaDePuntos.oroAtras,
        adelante: EsferaDePuntos.oroAdelante,
        hablando: hablando,
        palabras: palabras,
      ),
    ),
  ),
);

PintorEsferaDePuntos _pintor(WidgetTester tester) {
  final lienzo = find.descendant(
    of: find.byType(EsferaDePuntos),
    matching: find.byType(CustomPaint),
  );
  return tester.widget<CustomPaint>(lienzo).painter! as PintorEsferaDePuntos;
}

/// Cuánto giró de [a] a [b] (en radianes), aunque haya dado la vuelta.
double _giro(double a, double b) => (b - a) % (2 * math.pi);

void main() {
  testWidgets('gira sola, como un GIF: una vuelta cada 9 s', (tester) async {
    await tester.pumpWidget(_esfera());
    await tester.pump();
    final antes = _pintor(tester).angulo();

    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    final giro = _giro(antes, _pintor(tester).angulo());
    expect(giro, closeTo(2 * math.pi / 9, 0.01));
  });

  testWidgets('hablando se queda quieta', (tester) async {
    await tester.pumpWidget(_esfera(hablando: true));
    await tester.pump();
    final antes = _pintor(tester).angulo();

    await tester.pump(const Duration(seconds: 1));
    expect(_pintor(tester).angulo(), antes);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('al callar vuelve a girar', (tester) async {
    await tester.pumpWidget(_esfera(hablando: true));
    await tester.pumpWidget(_esfera());
    await tester.pump();
    final antes = _pintor(tester).angulo();

    await tester.pump(const Duration(seconds: 1));
    final giro = _giro(antes, _pintor(tester).angulo());
    expect(giro, closeTo(2 * math.pi / 9, 0.01));
  });

  testWidgets('cada palabra la hace latir un instante', (tester) async {
    await tester.pumpWidget(_esfera(hablando: true));
    await tester.pump();
    expect(_pintor(tester).pulso(), 0);

    await tester.pumpWidget(_esfera(hablando: true, palabras: 1));
    await tester.pump(const Duration(milliseconds: 140));
    expect(_pintor(tester).pulso(), greaterThan(0.9));

    await tester.pump(const Duration(milliseconds: 200));
    expect(_pintor(tester).pulso(), 0);
  });

  testWidgets('con animaciones reducidas queda quieta', (tester) async {
    Widget esfera(int palabras) {
      return MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: EsferaDePuntos(
              atras: EsferaDePuntos.oroAtras,
              adelante: EsferaDePuntos.oroAdelante,
              hablando: true,
              palabras: palabras,
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(esfera(0));
    await tester.pumpWidget(esfera(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse);
    expect(_pintor(tester).pulso(), 0);
  });

  test('los puntos quedan sobre la esfera, de atrás hacia adelante', () {
    final puntos = PintorEsferaDePuntos.esfera(110, 1.3);
    expect(puntos, hasLength(110));
    for (final (z, x, y) in puntos) {
      expect(x * x + y * y + z * z, closeTo(1, 1e-9));
    }
    for (var i = 1; i < puntos.length; i++) {
      expect(puntos[i].$1, greaterThanOrEqualTo(puntos[i - 1].$1));
    }
  });
}
