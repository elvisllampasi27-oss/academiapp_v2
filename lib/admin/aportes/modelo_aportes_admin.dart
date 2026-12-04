import '../../features/aportes/domain/aporte.dart';
import '../../features/aportes/domain/subida_aporte.dart';

/// Un aporte tal como lo revisa el administrador en el tablero.
class AporteRevision {
  final String id;
  final TipoAporte tipo;
  final String titulo;
  final String descripcion;
  final String docenteUid;
  final String docenteNombre;
  final String curso;
  final String tema;
  final EstadoAporte estado;
  final int duracionSeg;
  final int bytes;
  final int fotos;
  final String? motivo;
  final DateTime? creadoEn;

  /// PDF y fotos: la copia con marca de agua (la arma el servidor).
  final bool descargaLista;
  final String? descargaError;

  const AporteRevision({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.docenteUid,
    required this.docenteNombre,
    required this.curso,
    required this.tema,
    required this.estado,
    this.descripcion = '',
    this.duracionSeg = 0,
    this.bytes = 0,
    this.fotos = 0,
    this.motivo,
    this.creadoEn,
    this.descargaLista = false,
    this.descargaError,
  });

  /// [m] con `creadoEn` ya convertido a DateTime (o sin él).
  factory AporteRevision.desdeMapa(String id, Map<String, dynamic> m) {
    int entero(String k) => (m[k] as num?)?.toInt() ?? 0;
    final creado = m['creadoEn'];
    return AporteRevision(
      id: id,
      tipo: TipoAporte.values.firstWhere(
        (t) => t.name == m['tipo'],
        orElse: () => TipoAporte.video,
      ),
      titulo: m['titulo'] as String? ?? '',
      descripcion: m['descripcion'] as String? ?? '',
      docenteUid: m['docenteUid'] as String? ?? '',
      docenteNombre: m['docenteNombre'] as String? ?? 'Docente',
      curso: m['curso'] as String? ?? '',
      tema: m['tema'] as String? ?? '',
      estado: EstadoAporte.desde(m['estado']),
      duracionSeg: entero('duracionSeg'),
      bytes: entero('bytes'),
      fotos: entero('fotos'),
      motivo: m['motivoTexto'] as String?,
      creadoEn: creado is DateTime ? creado : null,
      descargaLista: m['descargaLista'] == true,
      descargaError: m['descargaError'] as String?,
    );
  }

  /// Cómo va la descarga con marca de agua (null: videos y no publicados).
  String? get estadoDescarga {
    if (tipo == TipoAporte.video || estado != EstadoAporte.aprobada) {
      return null;
    }
    if (descargaLista) return 'Lista, con marca de agua';
    if (descargaError case final error?) return 'No se pudo armar: $error';
    return 'Preparando…';
  }

  /// «Video · 2:35 · 41.0 MB», «PDF · 1.2 MB», «5 fotos · 2.3 MB».
  String get medida {
    final mb = '${(bytes / 1000000).toStringAsFixed(1)} MB';
    return switch (tipo) {
      TipoAporte.video => 'Video · ${duracionTexto(duracionSeg)} · $mb',
      TipoAporte.pdf => 'PDF · $mb',
      TipoAporte.fotos => '$fotos fotos · $mb',
    };
  }
}

/// Las tres columnas del tablero.
enum ColumnaTablero {
  porRevisar('Por revisar'),
  publicados('Publicados'),
  noPublicados('No publicados');

  final String titulo;

  const ColumnaTablero(this.titulo);
}

/// En qué columna cae un estado (los que no se revisan, en ninguna).
ColumnaTablero? columnaDe(EstadoAporte estado) => switch (estado) {
  EstadoAporte.pendiente => ColumnaTablero.porRevisar,
  EstadoAporte.aprobada || EstadoAporte.oculta => ColumnaTablero.publicados,
  EstadoAporte.rechazada => ColumnaTablero.noPublicados,
  _ => null,
};

/// Lo que se puede hacer con un aporte: las mismas acciones que acepta la
/// función decidirAporte.
enum AccionAporte {
  aprobar('Aprobar y publicar'),
  rechazar('No publicar'),
  ocultar('Ocultar'),
  reabrir('Volver a revisar');

  final String etiqueta;

  const AccionAporte(this.etiqueta);

  /// Rechazar y ocultar piden un motivo (lo ve el docente).
  bool get pideMotivo =>
      this == AccionAporte.rechazar || this == AccionAporte.ocultar;
}

List<AccionAporte> accionesPara(EstadoAporte estado) => switch (estado) {
  EstadoAporte.pendiente => const [AccionAporte.rechazar, AccionAporte.aprobar],
  EstadoAporte.aprobada => const [AccionAporte.ocultar],
  EstadoAporte.oculta => const [AccionAporte.aprobar],
  EstadoAporte.rechazada => const [AccionAporte.reabrir],
  _ => const [],
};

/// Docentes con más aportes publicados, de más a menos (para la beca).
List<(String, int)> docentesConMasPublicados(
  List<AporteRevision> aportes, {
  int cuantos = 5,
}) {
  final cuenta = <String, int>{};
  for (final a in aportes) {
    if (a.estado == EstadoAporte.aprobada) {
      cuenta[a.docenteNombre] = (cuenta[a.docenteNombre] ?? 0) + 1;
    }
  }
  final lista = [for (final e in cuenta.entries) (e.key, e.value)];
  lista.sort((a, b) => b.$2.compareTo(a.$2));
  return lista.take(cuantos).toList();
}
