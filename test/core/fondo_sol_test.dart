import 'package:academiapp_v2/core/presentation/fondo_sol.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final estilo in EstiloSol.values) {
    testWidgets('el sol ${estilo.letra} se dibuja sin estorbar los toques', (
      tester,
    ) async {
      var toques = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                FondoSol(estilo: estilo),
                Center(
                  child: TextButton(
                    onPressed: () => toques++,
                    child: const Text('Tocar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tocar'));
      expect(toques, 1);
    });
  }
}
