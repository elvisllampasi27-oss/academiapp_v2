import '../domain/aporte.dart';
import '../domain/repositorio_aportes.dart';

/// Aportes de ejemplo para ver el scroll antes de tener Bunny y Storage.
/// Solo se usan con `--dart-define=APORTES_DEMO=true`; los docentes y
/// títulos son inventados.
class RepositorioAportesDePrueba implements RepositorioAportes {
  RepositorioAportesDePrueba({this.vistasHoy = 0, this.topeDiario = 40});

  /// Lo que hizo el alumno (solo mientras la app está abierta).
  final meGusta = <String>{};
  final guardadosIds = <String>[];
  final pedidos = <String>{};
  final sinInteres = <String>{};
  int vistasHoy;
  final int topeDiario;

  static const ejemplos = [
    Aporte(
      id: 'demo-1',
      tipo: TipoAporte.video,
      titulo: 'Regla de tres compuesta: 3 ejemplos',
      docenteUid: 'demo-ana',
      docenteNombre: 'Prof. Ana Q.',
      curso: 'Razonamiento Matemático',
      tema: 'Regla de tres',
      medida: 155,
      meGusta: 128,
    ),
    Aporte(
      id: 'demo-2',
      tipo: TipoAporte.pdf,
      titulo: 'Fórmulas de repaso para el examen',
      docenteUid: 'demo-luis',
      docenteNombre: 'Prof. Luis M.',
      curso: 'Otros',
      tema: 'Repaso general',
      medida: 3,
      meGusta: 54,
    ),
    Aporte(
      id: 'demo-3',
      tipo: TipoAporte.fotos,
      titulo: 'Ejercicios resueltos en la pizarra',
      docenteUid: 'demo-rosa',
      docenteNombre: 'Prof. Rosa T.',
      curso: 'Otros',
      tema: 'Ejercicios',
      medida: 5,
      meGusta: 31,
    ),
    Aporte(
      id: 'demo-4',
      tipo: TipoAporte.video,
      titulo: 'La célula en un minuto',
      docenteUid: 'demo-rosa',
      docenteNombre: 'Prof. Rosa T.',
      curso: 'Biología',
      tema: 'La célula',
      medida: 70,
      meGusta: 96,
    ),
    Aporte(
      id: 'demo-5',
      tipo: TipoAporte.video,
      titulo: 'Leyes de Newton con ejemplos',
      docenteUid: 'demo-luis',
      docenteNombre: 'Prof. Luis M.',
      curso: 'Física',
      tema: 'Leyes de Newton',
      medida: 178,
      meGusta: 77,
    ),
    Aporte(
      id: 'demo-6',
      tipo: TipoAporte.pdf,
      titulo: 'Porcentajes: resumen y trucos',
      docenteUid: 'demo-ana',
      docenteNombre: 'Prof. Ana Q.',
      curso: 'Razonamiento Matemático',
      tema: 'Porcentajes',
      medida: 4,
      meGusta: 40,
    ),
    Aporte(
      id: 'demo-7',
      tipo: TipoAporte.fotos,
      titulo: 'Funciones inorgánicas en 4 fotos',
      docenteUid: 'demo-luis',
      docenteNombre: 'Prof. Luis M.',
      curso: 'Química',
      tema: 'Funciones inorgánicas',
      medida: 4,
      meGusta: 22,
    ),
  ];

  @override
  Future<bool> disponible() async => true;

  @override
  Future<SesionAportes> sesion() async => SesionAportes(
    meGusta: {...meGusta},
    guardados: {...guardadosIds},
    sinInteres: {...sinInteres},
    vistasHoy: vistasHoy,
    topeDiario: topeDiario,
  );

  @override
  Future<List<Aporte>> publicados({String? curso, String? tema}) async {
    final filtro = FiltroAportes(curso: curso, tema: tema);
    return ejemplos.where(filtro.acepta).toList();
  }

  @override
  Future<List<Aporte>> guardados() async => [
    for (final id in guardadosIds.reversed)
      ...ejemplos.where((a) => a.id == id),
  ];

  @override
  Future<List<String>> archivos(Aporte aporte) async => const [];

  @override
  Future<String?> descarga(Aporte aporte) async => null;

  @override
  Future<void> noMeInteresa(String docenteUid, bool valor) async {
    if (valor) {
      sinInteres.add(docenteUid);
    } else {
      sinInteres.remove(docenteUid);
    }
  }

  @override
  Future<int> marcar(String aporteId, MarcaAporte marca, bool valor) async {
    switch (marca) {
      case MarcaAporte.meGusta:
        if (valor) {
          meGusta.add(aporteId);
        } else {
          meGusta.remove(aporteId);
        }
      case MarcaAporte.guardado:
        guardadosIds.remove(aporteId);
        if (valor) guardadosIds.add(aporteId);
    }
    final base = ejemplos.firstWhere((a) => a.id == aporteId).meGusta;
    return base + (meGusta.contains(aporteId) ? 1 : 0);
  }

  @override
  Future<bool> pedirTema(String curso, String tema) async =>
      pedidos.add('$curso/$tema');

  @override
  Future<void> anotarVistas(int vistasHoy) async {
    this.vistasHoy = vistasHoy;
  }
}
