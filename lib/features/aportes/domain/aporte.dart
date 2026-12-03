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

  /// El texto del botón del filtro.
  String get etiqueta => tema ?? curso ?? tipo?.etiqueta ?? 'Todo';

  /// Para pedir un tema: solo tiene sentido con un tema elegido.
  bool get tieneTema => curso != null && tema != null;
}

/// Cursos que tienen aportes, en el orden en que aparecen.
List<String> cursosCon(List<Aporte> aportes) {
  final cursos = <String>{};
  for (final a in aportes) {
    cursos.add(a.curso);
  }
  return cursos.toList();
}

/// Temas de un curso que tienen aportes, con cuántos hay de cada uno.
Map<String, int> temasDe(List<Aporte> aportes, String curso) {
  final cuenta = <String, int>{};
  for (final a in aportes) {
    if (a.curso == curso) cuenta[a.tema] = (cuenta[a.tema] ?? 0) + 1;
  }
  return cuenta;
}
