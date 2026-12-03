/// Cada aporte es de un solo tipo.
enum TipoAporte {
  video('Video'),
  pdf('PDF'),
  fotos('Fotos');

  final String etiqueta;

  const TipoAporte(this.etiqueta);
}

/// Un aporte publicado, tal como lo ve el alumno en el scroll.
class Aporte {
  final String id;
  final TipoAporte tipo;
  final String titulo;
  final String docenteUid;
  final String docenteNombre;

  /// Curso del temario, u «Otros».
  final String curso;
  final String tema;

  /// Video: duración en segundos. PDF: páginas. Fotos: cuántas son.
  final int medida;
  final int meGusta;

  const Aporte({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.docenteUid,
    required this.docenteNombre,
    required this.curso,
    required this.tema,
    required this.medida,
    this.meGusta = 0,
  });

  /// La etiqueta de arriba del título: «Video · 2:35», «PDF · 3 páginas».
  String get detalle => switch (tipo) {
    TipoAporte.video => 'Video · ${duracionTexto(medida)}',
    TipoAporte.pdf => 'PDF · $medida ${medida == 1 ? 'página' : 'páginas'}',
    TipoAporte.fotos => 'Fotos · $medida',
  };
}

/// 155 → «2:35».
String duracionTexto(int segundos) {
  final minutos = segundos ~/ 60;
  final resto = (segundos % 60).toString().padLeft(2, '0');
  return '$minutos:$resto';
}

/// Lo que eligió el alumno en el filtro (null: todos).
class FiltroAportes {
  final TipoAporte? tipo;
  final String? curso;
  final String? tema;

  const FiltroAportes({this.tipo, this.curso, this.tema});

  static const todo = FiltroAportes();

  bool acepta(Aporte a) =>
      (tipo == null || a.tipo == tipo) &&
      (curso == null || a.curso == curso) &&
      (tema == null || a.tema == tema);

  /// Qué estás viendo, en pocas palabras (lo lee el lector de pantalla).
  String get etiqueta => tema ?? curso ?? tipo?.etiqueta ?? 'Todo';

  /// Hay algo elegido: el ícono del filtro lleva un punto.
  bool get activo => tipo != null || curso != null || tema != null;

  /// Para pedir un tema: solo tiene sentido con un tema elegido.
  bool get tieneTema => curso != null && tema != null;
}

/// Un curso del temario con sus temas (12, o 13 en Anatomía), para el
/// filtro. «Otros» no es un curso: no tiene temas fijos.
class CursoDelFiltro {
  final String nombre;
  final List<String> temas;

  const CursoDelFiltro({required this.nombre, required this.temas});
}

/// El «curso» de lo que no es del temario.
const cursoOtros = 'Otros';
