import 'dart:io';

import 'package:academiapp_v2/app/pestanas_estudiante.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la barra de la casa sigue el orden de PestanaEstudiante', () {
    final codigo = File('lib/app/home_estudiante.dart').readAsStringSync();
    final patron = RegExp(r'etiqueta: PestanaEstudiante\.(\w+)\.etiqueta');
    final orden = [for (final m in patron.allMatches(codigo)) m.group(1)];

    expect(orden, [for (final p in PestanaEstudiante.values) p.name]);
  });

  test('Perfil es la última pestaña (la que ocupará Aportes)', () {
    expect(PestanaEstudiante.values.last, PestanaEstudiante.perfil);
    expect(PestanaEstudiante.perfil.index, 4);
  });
}
