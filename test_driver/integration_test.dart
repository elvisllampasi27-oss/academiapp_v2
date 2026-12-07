import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Corre las pruebas de `integration_test/` con `flutter drive` y guarda
/// las capturas (`--dart-define=CAPTURAS=true`) en build/capturas_e2e/.
Future<void> main() => integrationDriver(onScreenshot: _guardarCaptura);

Future<bool> _guardarCaptura(
  String nombre,
  List<int> imagen, [
  Map<String, Object?>? argumentos,
]) async {
  final archivo = File('build/capturas_e2e/$nombre.png');
  await archivo.create(recursive: true);
  await archivo.writeAsBytes(imagen);
  return true;
}
