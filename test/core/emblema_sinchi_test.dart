import 'package:academiapp_v2/core/presentation/emblema_sinchi.dart';
import 'package:academiapp_v2/core/presentation/zoom_desde.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _emblema({bool hablando = false, int palabras = 0}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: EmblemaSinchi(hablando: hablando, palabras: palabras),
    ),
  ),
);

void main() {
  group('emblema', () {
    testWidgets('en reposo está quieto', (tester) async {
      await tester.pumpWidget(_emblema());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('gira mientras habla y para al callar', (tester) async {
      await tester.pumpWidget(_emblema(hablando: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(_emblema());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('cada palabra lo hace latir un instante', (tester) async {
      await tester.pumpWidget(_emblema());
      await tester.pumpWidget(_emblema(palabras: 1));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('con animaciones reducidas no se mueve', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: EmblemaSinchi(hablando: true, palabras: 3),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  test('la esfera reparte todos los puntos dentro del círculo', () {
    final puntos = PintorEsferaFibonacci.esfera(120, 1.3);
    expect(puntos, hasLength(120));
    for (final (z, x, y) in puntos) {
      expect(x * x + y * y + z * z, closeTo(1, 1e-9));
    }
    // Mitad adelante y mitad atrás, más o menos.
    final adelante = puntos.where((p) => p.$1 >= 0).length;
    expect(adelante, inInclusiveRange(45, 75));
  });

  group('zoom', () {
    test('la alineación deja quieto el punto de origen', () {
      const pantalla = Size(400, 800);
      expect(
        alineacionDesde(const Offset(200, 400), pantalla),
        Alignment.center,
      );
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
  });
}
