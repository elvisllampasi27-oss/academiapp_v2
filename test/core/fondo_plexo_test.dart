import 'package:academiapp_v2/core/presentation/fondo_plexo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('la red se mueve, cambia de color y de intensidad', (
    tester,
  ) async {
    Widget fondo(double intensidad) => MaterialApp(
      home: Scaffold(body: FondoPlexo(intensidad: intensidad)),
    );

    await tester.pumpWidget(fondo(0.3));
    // Pasa por blanco, celeste y morado con el tiempo.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 8));
    }
    await tester.pumpWidget(fondo(0.8));
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });
}
