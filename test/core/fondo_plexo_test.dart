import 'package:academiapp_v2/core/presentation/fondo_plexo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final forma in FormaPlexo.values) {
    testWidgets('la red ${forma.name} se mueve y transmuta de color', (
      tester,
    ) async {
      Widget fondo(Color color) => MaterialApp(
        home: Scaffold(
          body: FondoPlexo(forma: forma, color: color),
        ),
      );

      await tester.pumpWidget(fondo(const Color(0xFF4ADE80)));
      await tester.pump(const Duration(seconds: 2));
      // Otra sección: la red pasa al color nuevo mientras sigue moviéndose.
      await tester.pumpWidget(fondo(const Color(0xFFC084FC)));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(seconds: 2));

      expect(tester.takeException(), isNull);
    });
  }
}
