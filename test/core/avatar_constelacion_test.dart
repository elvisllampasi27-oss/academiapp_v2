import 'package:academiapp_v2/core/presentation/avatar_constelacion.dart';
import 'package:academiapp_v2/features/identity/domain/entities/usuario_academiapp.dart';
import 'package:academiapp_v2/features/identity/presentation/pages/perfil_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada animal une puntos que existen y caben en su cuadrícula', () {
    for (final animal in AnimalAvatar.values) {
      final puntos = animal.puntos;
      expect(puntos, isNotEmpty, reason: animal.nombre);
      for (final p in puntos) {
        expect(p.dx, inInclusiveRange(0, 64), reason: animal.nombre);
        expect(p.dy, inInclusiveRange(0, 64), reason: animal.nombre);
      }
      for (final (a, b) in animal.lineas) {
        expect(a, lessThan(puntos.length), reason: animal.nombre);
        expect(b, lessThan(puntos.length), reason: animal.nombre);
      }
      for (final ala in animal.alas) {
        expect(ala, lessThan(puntos.length), reason: animal.nombre);
      }
    }
  });

  test('lee el avatar guardado; sin uno (o uno raro), el cóndor', () {
    expect(AnimalAvatar.desde('colibri'), AnimalAvatar.colibri);
    expect(AnimalAvatar.desde(null), AnimalAvatar.condor);
    expect(AnimalAvatar.desde('dragon'), AnimalAvatar.condor);
  });

  testWidgets('desde el perfil elige otro animal', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final avatar = ValueNotifier(AnimalAvatar.condor);
    addTearDown(avatar.dispose);
    final elegidos = <AnimalAvatar>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PerfilPage(
            usuario: UsuarioAcademiApp(
              uid: 'u1',
              correo: 'ana@correo.pe',
              nombre: 'Ana',
              rol: RolUsuario.estudiante,
              estado: EstadoUsuario.activo,
              fechaCreacion: DateTime(2026, 11, 1),
            ),
            onCerrarSesion: () {},
            avatar: avatar,
            onCambiarAvatar: elegidos.add,
          ),
        ),
      ),
    );

    // Los avatares se mueven siempre: se avanza el reloj en vez de esperar
    // a que todo se quede quieto (y a que termine la entrada en cascada).
    await tester.pump(const Duration(seconds: 2));
    // La ventana sube desde abajo: un cuadro para que arranque y otro para
    // que termine de subir.
    await tester.tap(find.text('Cambiar avatar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Elige tu avatar'), findsOneWidget);

    await tester.tap(find.text('Colibrí'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(elegidos, [AnimalAvatar.colibri]);
    expect(find.text('Elige tu avatar'), findsNothing);
  });
}
