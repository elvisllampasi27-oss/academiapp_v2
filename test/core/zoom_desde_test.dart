import 'package:academiapp_v2/core/presentation/zoom_desde.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la alineación deja quieto el punto de origen', () {
    const pantalla = Size(400, 800);
    expect(alineacionDesde(const Offset(200, 400), pantalla), Alignment.center);
    expect(
      alineacionDesde(const Offset(400, 800), pantalla),
      Alignment.bottomRight,
    );
    final a = alineacionDesde(const Offset(370, 650), pantalla);
    // El punto que queda fijo es justo el origen.
    expect(a.withinRect(Offset.zero & pantalla), const Offset(370, 650));
  });

  test('fuera de la pantalla se queda en el borde', () {
    expect(
      alineacionDesde(const Offset(-50, 900), const Size(400, 800)),
      Alignment.bottomLeft,
    );
  });
}
