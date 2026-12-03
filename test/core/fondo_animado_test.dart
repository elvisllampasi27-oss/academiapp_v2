import 'package:academiapp_v2/core/presentation/fondo_animado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final tipo in AnimacionFondo.values) {
    testWidgets('el fondo ${tipo.nombre} se mueve sin errores', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FondoAnimado(tipo: tipo, tamano: 0.5)),
        ),
      );
      // Avanza el reloj: las manchas y estrellas se mueven.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }
}
