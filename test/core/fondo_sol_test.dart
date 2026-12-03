import 'package:academiapp_v2/core/presentation/colores_app.dart';
import 'package:academiapp_v2/core/presentation/fondo_sol.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final estilo in EstiloSol.values) {
    testWidgets('el sol ${estilo.nombre} se dibuja sin estorbar los toques', (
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

    // El círculo es oscuro: solo su borde izquierdo brilla. (Un error lo
    // pintaba entero de blanco.)
    testWidgets('el sol ${estilo.nombre} es oscuro por dentro', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final clave = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: clave,
          child: ColoredBox(
            color: ColoresApp.fondo,
            child: FondoSol(estilo: estilo),
          ),
        ),
      );

      final limite =
          clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final datos = await tester.runAsync(() async {
        final imagen = await limite.toImage();
        return imagen.toByteData();
      });
      // Un punto dentro del círculo, lejos de su borde izquierdo.
      const x = 380;
      const y = 60;
      final rojo = datos!.getUint8((y * 400 + x) * 4);
      expect(rojo, lessThan(60));
    });
  }
}
