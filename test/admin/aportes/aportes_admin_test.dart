import 'package:academiapp_v2/admin/aportes/aportes_admin_page.dart';
import 'package:academiapp_v2/admin/aportes/modelo_aportes_admin.dart';
import 'package:academiapp_v2/admin/aportes/repositorio_aportes_admin.dart';
import 'package:academiapp_v2/admin/tema_panel.dart';
import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/domain/configuracion_aportes.dart';
import 'package:academiapp_v2/features/aportes/domain/subida_aporte.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AporteRevision _aporte(
  String id,
  String titulo,
  EstadoAporte estado, {
  TipoAporte tipo = TipoAporte.video,
  String docente = 'Prof. Ana Q.',
}) => AporteRevision(
  id: id,
  tipo: tipo,
  titulo: titulo,
  docenteUid: 'ana',
  docenteNombre: docente,
  curso: 'Aritmética',
  tema: 'Regla de tres',
  estado: estado,
  duracionSeg: 155,
  bytes: 41000000,
  creadoEn: DateTime(2026, 12, 3),
);

class _Repositorio implements RepositorioAportesAdmin {
  final todos = [
    _aporte('a', 'Regla de tres en 2 minutos', EstadoAporte.pendiente),
    _aporte('b', 'Mis apuntes de MCD', EstadoAporte.aprobada),
    _aporte('c', 'Truco de porcentajes', EstadoAporte.rechazada),
  ];
  var config = const ConfiguracionAportes();
  final acciones = <String>[];

  @override
  Stream<int> porRevisar() => const Stream.empty();

  @override
  Future<List<AporteRevision>> aportes() async => [...todos];

  @override
  Future<List<String>> enlaces(String aporteId) async => [
    'https://archivos.test/$aporteId.mp4',
  ];

  @override
  Future<void> decidir(
    String aporteId,
    AccionAporte accion, {
    String? motivo,
  }) async {
    final extra = motivo == null ? '' : ': $motivo';
    acciones.add('${accion.name} $aporteId$extra');
  }

  @override
  Future<ConfiguracionAportes> configuracion() async => config;

  @override
  Future<void> guardarConfiguracion(ConfiguracionAportes c) async {
    config = c;
    acciones.add('config ${c.activo} ${c.soloAdmin} ${c.porcentaje}');
  }
}

void main() {
  late _Repositorio repositorio;
  final abiertos = <Uri>[];

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: temaPanel(),
        home: Scaffold(
          body: AportesAdminPage(
            repositorio: repositorio,
            abrirEnlace: (uri) async {
              abiertos.add(uri);
              return true;
            },
            ahora: () => DateTime(2026, 12, 4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repositorio = _Repositorio();
    abiertos.clear();
  });

  testWidgets('mira el video y lo aprueba', (tester) async {
    await montar(tester);

    expect(find.text('Por revisar · 1'), findsOneWidget);
    expect(find.text('Video · 2:35 · 41.0 MB'), findsOneWidget);
    await tester.tap(find.text('Ver video'));
    await tester.pump();
    expect(abiertos.single.path, '/a.mp4');

    await tester.tap(find.text('Aprobar y publicar'));
    await tester.pumpAndSettle();
    expect(repositorio.acciones, ['aprobar a']);
  });

  testWidgets('no lo publica con un motivo', (tester) async {
    await montar(tester);

    await tester.tap(find.text('No publicar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiene un error en la explicación.'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'No publicar'));
    await tester.pumpAndSettle();
    expect(repositorio.acciones, [
      'rechazar a: Tiene un error en la explicación.',
    ]);
  });

  testWidgets('oculta un publicado y reabre un rechazado', (tester) async {
    await montar(tester);

    await tester.tap(find.text('Publicados · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Aprobar y publicar'), findsNothing);
    await tester.tap(find.text('Ocultar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Motivo (lo ve el docente)'),
      'Lo reportaron varios alumnos.',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Ocultar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('No publicados · 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver a revisar'));
    await tester.pumpAndSettle();
    expect(repositorio.acciones, [
      'ocultar b: Lo reportaron varios alumnos.',
      'reabrir c',
    ]);
  });

  testWidgets('enciende Aportes solo para administradores', (tester) async {
    await montar(tester);

    expect(find.text('10 % de alumnos'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(repositorio.acciones, ['config true true 0']);

    await tester.tap(find.text('10 % de alumnos'));
    await tester.pumpAndSettle();
    expect(repositorio.acciones.last, 'config true false 10');
  });

  test('ranking: docentes con más publicados', () {
    final lista = [
      _aporte('1', 'x', EstadoAporte.aprobada, docente: 'Beto'),
      _aporte('2', 'x', EstadoAporte.aprobada, docente: 'Ana'),
      _aporte('3', 'x', EstadoAporte.aprobada, docente: 'Ana'),
      _aporte('4', 'x', EstadoAporte.rechazada, docente: 'Beto'),
    ];
    expect(docentesConMasPublicados(lista), [('Ana', 2), ('Beto', 1)]);
  });

  test('estado de la descarga con marca de agua', () {
    final base = {'tipo': 'pdf', 'estado': 'aprobada'};
    AporteRevision pdf(Map<String, Object> extra) {
      return AporteRevision.desdeMapa('p', {...base, ...extra});
    }

    expect(pdf({}).estadoDescarga, 'Preparando…');
    expect(pdf({'descargaLista': true}).estadoDescarga, startsWith('Lista'));
    expect(
      pdf({'descargaError': 'Sin páginas'}).estadoDescarga,
      'No se pudo armar: Sin páginas',
    );
    expect(_aporte('v', 'x', EstadoAporte.aprobada).estadoDescarga, isNull);
  });

  test('acciones según el estado', () {
    expect(accionesPara(EstadoAporte.pendiente), [
      AccionAporte.rechazar,
      AccionAporte.aprobar,
    ]);
    expect(accionesPara(EstadoAporte.subiendo), isEmpty);
    expect(columnaDe(EstadoAporte.oculta), ColumnaTablero.publicados);
  });
}
