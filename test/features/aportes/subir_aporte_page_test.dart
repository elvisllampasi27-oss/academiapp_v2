import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/domain/configuracion_aportes.dart';
import 'package:academiapp_v2/features/aportes/domain/subida_aporte.dart';
import 'package:academiapp_v2/features/aportes/presentation/aportes_docente_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepoFalso implements RepositorioSubidaAportes {
  final List<MiAporte> mios;
  final pedidos = <PedidoSubida>[];
  final subidas = <String>[];
  final confirmados = <String>[];
  String? falloAlPedir;

  final List<TemaPedido> pedidosDeAlumnos;

  _RepoFalso({this.mios = const [], this.pedidosDeAlumnos = const []});

  @override
  Future<TicketSubida> pedir(PedidoSubida pedido) async {
    if (falloAlPedir case final mensaje?) throw ErrorSubida(mensaje);
    pedidos.add(pedido);
    return TicketSubida(
      aporteId: pedido.aporteId,
      rutas: ['aportes/profe/${pedido.aporteId}/documento'],
      reintento: false,
    );
  }

  @override
  Future<void> subir(
    String ruta,
    ArchivoElegido archivo,
    void Function(double progreso) progreso,
  ) async {
    progreso(1);
    subidas.add(ruta);
  }

  @override
  Future<EstadoAporte> confirmar(String aporteId) async {
    confirmados.add(aporteId);
    return EstadoAporte.pendiente;
  }

  @override
  Stream<List<MiAporte>> misAportes(String uid) => Stream.value(mios);

  @override
  Future<List<TemaPedido>> temasPedidos() async => pedidosDeAlumnos;
}

Future<List<ArchivoElegido>> _unPdf(TipoAporte tipo, bool camara) async => [
  ArchivoElegido(
    nombre: 'formulas.pdf',
    ruta: '/tmp/formulas.pdf',
    bytes: 1200000,
    tipoContenido: 'application/pdf',
    leer: () => Stream.value(const [1, 2, 3]),
  ),
];

Future<void> _abrir(
  WidgetTester tester,
  _RepoFalso repo, {
  ConfiguracionAportes config = const ConfiguracionAportes(activo: true),
}) async {
  // Una pantalla alta: todo el formulario se ve sin desplazar (si no, la
  // barra de abajo tapa la casilla y el toque le cae al botón).
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: AportesDocentePage(
        uid: 'profe',
        repositorio: repo,
        configuracion: () async => config,
        cursos: () async => const [
          CursoDelFiltro(nombre: 'Biología', temas: ['La célula']),
        ],
        elegir: _unPdf,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('con Aportes apagado, avisa y no deja subir', (tester) async {
    await _abrir(tester, _RepoFalso(), config: const ConfiguracionAportes());

    final aviso = find.text('Aportes todavía no está abierto. Te avisaremos.');
    expect(aviso, findsOneWidget);
    expect(find.text('Subir'), findsNothing);
  });

  testWidgets('muestra mis aportes con su estado', (tester) async {
    final repo = _RepoFalso(
      mios: const [
        MiAporte(
          id: 'a',
          tipo: TipoAporte.video,
          titulo: 'La célula en un minuto',
          curso: 'Biología',
          tema: 'La célula',
          estado: EstadoAporte.pendiente,
        ),
      ],
    );
    await _abrir(tester, repo);

    expect(find.text('La célula en un minuto'), findsOneWidget);
    expect(find.text('En revisión'), findsOneWidget);
  });

  testWidgets('sube un PDF en Otros de punta a punta', (tester) async {
    final repo = _RepoFalso();
    await _abrir(tester, repo);

    await tester.tap(find.text('Subir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();

    // Sin archivo no se puede enviar.
    final enviar = find.widgetWithText(FilledButton, 'Enviar a revisión');
    expect(tester.widget<FilledButton>(enviar).onPressed, isNull);

    await tester.tap(find.text('Elegir'));
    await tester.pumpAndSettle();
    expect(find.text('formulas.pdf'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Título'),
      'Fórmulas de repaso',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(cursoOtros).last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tema (por ejemplo, Repaso general)'),
      'Repaso general',
    );
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.tap(enviar);
    await tester.pumpAndSettle();

    expect(repo.pedidos.single.tipo, TipoAporte.pdf);
    expect(repo.pedidos.single.curso, cursoOtros);
    expect(repo.pedidos.single.tema, 'Repaso general');
    expect(repo.subidas, hasLength(1));
    expect(repo.confirmados, [repo.pedidos.single.aporteId]);
    expect(find.text('Enviado. Lo revisaremos pronto.'), findsOneWidget);
  });

  testWidgets('un tema pedido llena curso y tema', (tester) async {
    final repo = _RepoFalso(
      pedidosDeAlumnos: const [
        TemaPedido(curso: 'Biología', tema: 'La célula', pedidos: 4),
        TemaPedido(curso: 'Física', tema: 'Ondas', pedidos: 9),
      ],
    );
    await _abrir(tester, repo);
    await tester.tap(find.text('Subir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();

    // Física no está en su temario: no se muestra.
    expect(find.text('Ondas · 9'), findsNothing);
    await tester.ensureVisible(find.text('La célula · 4'));
    await tester.tap(find.text('La célula · 4'));
    await tester.pumpAndSettle();
    expect(find.text('Biología'), findsOneWidget);
    expect(find.text('La célula'), findsOneWidget);
  });

  testWidgets('si el servidor dice que no, muestra el motivo', (tester) async {
    final repo = _RepoFalso()..falloAlPedir = 'Por hoy ya subiste 3.';
    await _abrir(tester, repo);

    await tester.tap(find.text('Subir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Título'),
      'Fórmulas de repaso',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Biología').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('La célula').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Enviar a revisión'));
    await tester.pumpAndSettle();

    expect(find.text('Por hoy ya subiste 3.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
  });
}
