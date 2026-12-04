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

Future<void> _abrir(
  WidgetTester tester, {
  RepositorioAportesDePrueba? repositorio,
  bool soloGuardados = false,
  ValueChanged<Aporte>? alReportar,
}) async {
  // Un celular (360 × 780).
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ScrollAportesPage(
          key: ValueKey(soloGuardados),
          repositorio: repositorio ?? RepositorioAportesDePrueba(),
          cursos: _cursos,
          soloGuardados: soloGuardados,
          alReportar: alReportar,
        ),
      ),
    ),
  );
  await tester.pump();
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

  testWidgets('guardar sale en Mis guardados', (tester) async {
    final repositorio = RepositorioAportesDePrueba();
    await _abrir(tester, repositorio: repositorio);

    await tester.tap(find.byTooltip('Guardar'));
    await tester.pump();
    expect(repositorio.guardadosIds, ['demo-1']);
    expect(find.text('Guardado'), findsOneWidget);

    await _abrir(tester, repositorio: repositorio, soloGuardados: true);
    expect(find.text('Regla de tres compuesta: 3 ejemplos'), findsOneWidget);
    expect(find.byTooltip('Filtrar'), findsNothing);
    expect(find.byTooltip('Volver'), findsOneWidget);
  });

  testWidgets('sin guardados: lo dice', (tester) async {
    await _abrir(tester, soloGuardados: true);
    expect(find.text('Aún no guardaste nada'), findsOneWidget);
  });

  testWidgets('con el tope del día cumplido, no sigue', (tester) async {
    final repositorio = RepositorioAportesDePrueba(vistasHoy: 40);
    await _abrir(tester, repositorio: repositorio);

    expect(find.text('Por hoy es todo'), findsOneWidget);
    expect(find.text('Regla de tres compuesta: 3 ejemplos'), findsNothing);
  });

  testWidgets('cuenta lo que ve para el tope', (tester) async {
    final repositorio = RepositorioAportesDePrueba(vistasHoy: 3);
    await _abrir(tester, repositorio: repositorio);
    expect(repositorio.vistasHoy, 4);
  });

  testWidgets('no me interesa queda guardado', (tester) async {
    final repositorio = RepositorioAportesDePrueba();
    await _abrir(tester, repositorio: repositorio);

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('No me interesa este docente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(repositorio.sinInteres, {'demo-ana'});
    expect(find.text('Regla de tres compuesta: 3 ejemplos'), findsNothing);
  });

  testWidgets('reportar pasa el aporte', (tester) async {
    final reportados = <Aporte>[];
    await _abrir(tester, alReportar: reportados.add);

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Reportar este aporte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(reportados.single.id, 'demo-1');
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
