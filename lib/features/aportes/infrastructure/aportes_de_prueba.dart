import '../domain/aporte.dart';
import '../domain/repositorio_aportes.dart';

/// Aportes de ejemplo para ver el scroll antes de tener Bunny y Storage.
/// Solo se usan con `--dart-define=APORTES_DEMO=true`; los docentes y
/// títulos son inventados.
class RepositorioAportesDePrueba implements RepositorioAportes {
  const RepositorioAportesDePrueba();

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
  Future<List<Aporte>> publicados() async => ejemplos;
}
