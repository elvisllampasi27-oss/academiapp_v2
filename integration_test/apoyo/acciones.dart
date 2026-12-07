import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Cada cuánto se avanza un cuadro mientras se espera.
const _paso = Duration(milliseconds: 100);

/// Lo máximo que se espera a que aparezca (o se vaya) algo en pantalla.
const _limite = Duration(seconds: 30);

/// Con `--dart-define=CAPTURAS=true` se guardan capturas (con `flutter drive`).
const _conCapturas = bool.fromEnvironment('CAPTURAS');

/// La app tiene animaciones que nunca terminan (el fondo de puntos, la esfera
/// del tutor), así que `pumpAndSettle` no sirve: se avanza cuadro a cuadro
/// hasta que aparece lo buscado, con un límite de tiempo.
Future<void> esperar(
  WidgetTester tester,
  Finder finder, {
  Duration limite = _limite,
}) async {
  final reloj = Stopwatch()..start();
  while (finder.evaluate().isEmpty) {
    if (reloj.elapsed > limite) {
      fail('Pasaron ${limite.inSeconds} s y no apareció: $finder');
    }
    await tester.pump(_paso);
  }
}

/// Como [esperar], pero hasta que [finder] ya no encuentre nada.
Future<void> esperarQueSeVaya(
  WidgetTester tester,
  Finder finder, {
  Duration limite = _limite,
}) async {
  final reloj = Stopwatch()..start();
  while (finder.evaluate().isNotEmpty) {
    if (reloj.elapsed > limite) {
      fail('Pasaron ${limite.inSeconds} s y sigue en pantalla: $finder');
    }
    await tester.pump(_paso);
  }
}

/// Deja correr medio segundo: transiciones de pantalla y entradas animadas.
Future<void> asentar(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(_paso);
  }
}

/// Espera a que aparezca, lo trae a la vista y lo toca.
///
/// Las pestañas viven en un `IndexedStack`: lo de una pestaña oculta sigue
/// en el árbol. Por eso se prefiere lo que de verdad recibe el toque
/// (`hitTestable`) y, entre eso, el último: el del diálogo que está encima.
Future<void> tocar(WidgetTester tester, Finder finder) async {
  await esperar(tester, finder);
  await asentar(tester);
  var objetivo = finder.hitTestable();
  if (objetivo.evaluate().isEmpty) {
    // Puede estar fuera de la pantalla: primero se desplaza hasta él.
    await tester.ensureVisible(finder.last);
    await tester.pump(_paso);
    objetivo = finder.hitTestable();
  }
  await tester.tap(objetivo.evaluate().isEmpty ? finder.last : objetivo.last);
  await asentar(tester);
}

/// Escribe en un campo de texto como lo haría el teclado.
Future<void> escribir(WidgetTester tester, Finder campo, String texto) async {
  await esperar(tester, campo);
  if (!tester.testTextInput.isRegistered) tester.testTextInput.register();
  await tester.ensureVisible(campo.last);
  await tester.enterText(campo.last, texto);
  await tester.pump(_paso);
}

/// Toca una pestaña de la barra de abajo por su nombre (la barra muestra
/// solo íconos; el nombre está en su etiqueta de accesibilidad).
Future<void> irAPestana(WidgetTester tester, String etiqueta) async {
  await tocar(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == etiqueta &&
          (widget.properties.button ?? false),
      description: 'pestaña «$etiqueta»',
    ),
  );
}

/// Cierra todas las pantallas abiertas encima de la casa del alumno.
Future<void> volverAlInicio(WidgetTester tester) async {
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .popUntil((ruta) => ruta.isFirst);
  await asentar(tester);
}

/// Guarda una captura de pantalla para el informe (solo con CAPTURAS=true).
/// Si no se puede (por ejemplo, sin `flutter drive`), la prueba sigue.
Future<void> capturar(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  String nombre,
) async {
  if (!_conCapturas) return;
  // Un segundo para que terminen las entradas animadas (diálogos, fundidos):
  // sin esto, «plan preparado» y «pausa» salían en negro.
  for (var i = 0; i < 10; i++) {
    await tester.pump(_paso);
  }
  try {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await binding.convertFlutterSurfaceToImage();
      } catch (_) {
        // Ya estaba convertida en esta prueba.
      }
      await tester.pump(_paso);
    }
    await binding.takeScreenshot(nombre);
  } catch (error) {
    debugPrint('No se pudo guardar la captura $nombre: $error');
  }
}
