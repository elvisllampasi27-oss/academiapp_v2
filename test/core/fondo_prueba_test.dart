import 'dart:io';

import 'package:academiapp_v2/core/presentation/ajustes_prueba.dart';
import 'package:academiapp_v2/core/presentation/fondo_plexo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada imagen de fondo está en la app', () {
    for (final fondo in FondoApp.values) {
      final ruta = fondo.ruta;
      if (ruta == null) continue;
      expect(File(ruta).lengthSync(), greaterThan(1000), reason: ruta);
    }
  });

  testWidgets('todos los fondos y colores se dibujan sin errores', (
    tester,
  ) async {
    final ajustes = AjustesPrueba();
    addTearDown(ajustes.dispose);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FondoDePrueba(ajustes: ajustes))),
    );
    for (final fondo in FondoApp.values) {
      ajustes.fondo.value = fondo;
      for (final color in ColorPlexo.values) {
        ajustes.color.value = color;
        // La red se mueve y cambia de color con el tiempo.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
      }
    }

    expect(tester.takeException(), isNull);
    ajustes.fondo.value = FondoApp.ola;
    await tester.pump();
    expect(find.byType(FondoPlexo), findsOneWidget);
  });
}
