import 'package:academiapp_v2/app/estudiante_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cambia de pestaña y construye cada una recien al abrirla', (
    tester,
  ) async {
    final indice = ValueNotifier(0);
    addTearDown(indice.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: EstudianteShell(
          indice: indice,
          pestanas: const [
            PestanaApp(
              etiqueta: 'Inicio',
              icono: Icons.home_outlined,
              contenido: Text('contenido inicio'),
            ),
            PestanaApp(
              etiqueta: 'Perfil',
              icono: Icons.person_outline,
              contenido: Text('contenido perfil'),
            ),
          ],
        ),
      ),
    );

    expect(find.text('contenido inicio'), findsOneWidget);
    // La pestaña Perfil todavía no existe: no hace lecturas innecesarias.
    expect(find.text('contenido perfil', skipOffstage: false), findsNothing);

    // Las pestañas no elegidas muestran solo su ícono.
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pump();

    expect(indice.value, 1);
    expect(find.text('contenido perfil'), findsOneWidget);
  });

  testWidgets('panel del perfil: abre y cierra', (tester) async {
    final indice = ValueNotifier(0);
    addTearDown(indice.dispose);
    final clave = GlobalKey<ScaffoldState>();

    await tester.pumpWidget(
      MaterialApp(
        home: EstudianteShell(
          indice: indice,
          claveScaffold: clave,
          panelPerfil: const Text('contenido del panel'),
          pestanas: const [
            PestanaApp(
              etiqueta: 'Inicio',
              icono: Icons.home_outlined,
              contenido: Text('contenido inicio'),
            ),
          ],
        ),
      ),
    );

    // Cerrado al entrar, y no se abre arrastrando desde el borde.
    expect(find.text('contenido del panel'), findsNothing);
    expect(clave.currentState!.widget.endDrawerEnableOpenDragGesture, isFalse);

    clave.currentState!.openEndDrawer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('contenido del panel'), findsOneWidget);

    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('contenido del panel'), findsNothing);
  });
}
