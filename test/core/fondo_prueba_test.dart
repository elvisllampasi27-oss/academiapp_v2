import 'dart:io';

import 'package:academiapp_v2/core/presentation/ajustes_prueba.dart';
import 'package:academiapp_v2/core/presentation/fondo_liquido.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada imagen de fondo está en la app', () {
    for (final imagen in ImagenFondo.values) {
      final ruta = imagen.ruta;
      if (ruta == null) continue;
      expect(File(ruta).lengthSync(), greaterThan(1000), reason: ruta);
    }
  });

  testWidgets('el fondo con imagen y líquido se dibuja sin errores', (
    tester,
  ) async {
    final ajustes = AjustesPrueba();
    addTearDown(ajustes.dispose);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FondoDePrueba(ajustes: ajustes))),
    );
    // El líquido sigue al dedo: entra, se mueve y se va.
    ajustes.toque.value = const Offset(100, 200);
    await tester.pump(const Duration(milliseconds: 500));
    ajustes.toque.value = const Offset(150, 260);
    await tester.pump(const Duration(milliseconds: 500));
    ajustes.toque.value = null;
    ajustes.imagen.value = ImagenFondo.montanas;
    ajustes.liquido.value = false;
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.byType(FondoLiquido), findsNothing);
  });
}
