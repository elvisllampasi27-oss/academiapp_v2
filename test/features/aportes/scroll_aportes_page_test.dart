import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/infrastructure/aportes_de_prueba.dart';
import 'package:academiapp_v2/features/aportes/presentation/scroll_aportes_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _cursos = [
  CursoDelFiltro(
    nombre: 'Razonamiento Matemático',
    temas: ['Regla de tres', 'Porcentajes', 'Logaritmos'],
  ),
  CursoDelFiltro(nombre: 'Biología', temas: ['La célula']),
];

Future<void> _abrir(WidgetTester tester) async {
  // Un celular (360 × 780).
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: ScrollAportesPage(
          repositorio: RepositorioAportesDePrueba(),
          cursos: _cursos,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// La ventana del filtro tarda en crecer y encogerse (el video sigue
/// animado, así que no sirve pumpAndSettle).
Future<void> _esperar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('muestra el primer aporte y da me gusta', (tester) async {
    await _abrir(tester);

    expect(find.text('Regla de tres compuesta: 3 ejemplos'), findsOneWidget);
    expect(find.text('128'), findsOneWidget);

    await tester.tap(find.byTooltip('Me gusta'));
    await tester.pump();
    expect(find.text('129'), findsOneWidget);
  });

  testWidgets('el filtro deja solo los PDF', (tester) async {
    await _abrir(tester);

    await tester.tap(find.byTooltip('Filtrar'));
    await _esperar(tester);
    await tester.tap(find.text('PDF'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Filtrar'));
    await _esperar(tester);

    // El título sale abajo y en la hoja del PDF.
    expect(find.text('PDF · 3 páginas'), findsOneWidget);
    expect(find.text('Fórmulas de repaso para el examen'), findsWidgets);
    expect(find.text('Regla de tres compuesta: 3 ejemplos'), findsNothing);
  });

  testWidgets('tema sin aportes: se puede pedir', (tester) async {
    await _abrir(tester);

    await tester.tap(find.byTooltip('Filtrar'));
    await _esperar(tester);

    // Tema no se abre sin curso.
    await tester.tap(find.text('Tema'));
    await _esperar(tester);
    expect(find.text('Logaritmos'), findsNothing);

    // Curso se despliega, se elige y se recoge.
    await tester.tap(find.text('Curso'));
    await _esperar(tester);
    await tester.tap(find.text('Razonamiento Matemático'));
    await _esperar(tester);
    expect(find.text('Biología'), findsNothing);

    await tester.tap(find.text('Tema'));
    await _esperar(tester);
    await tester.tap(find.text('Logaritmos'));
    await _esperar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Filtrar'));
    await _esperar(tester);

    expect(find.text('Aún no hay aportes de este tema'), findsOneWidget);
    await tester.tap(find.text('Pedir este tema'));
    await tester.pump();
    expect(find.text('Ya lo pediste'), findsOneWidget);
  });
}
