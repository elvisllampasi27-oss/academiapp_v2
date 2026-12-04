import 'dart:math';

import 'package:crypto/crypto.dart';

import 'aporte.dart';
import 'configuracion_aportes.dart';

/// En qué va un aporte (lo decide el servidor).
enum EstadoAporte {
  subiendo('Subiendo'),
  procesando('Procesando'),
  pendiente('En revisión'),
  aprobada('Publicado'),
  rechazada('No aprobado'),
  oculta('Oculto'),
  descartada('No llegó bien');

  final String etiqueta;

  const EstadoAporte(this.etiqueta);

  static EstadoAporte desde(Object? texto) {
    for (final e in EstadoAporte.values) {
      if (e.name == texto) return e;
    }
    return EstadoAporte.descartada;
  }
}

/// Un aporte del docente, para «Mis aportes».
class MiAporte {
  final String id;
  final TipoAporte tipo;
  final String titulo;
  final String curso;
  final String tema;
  final EstadoAporte estado;

  /// Por qué no se aprobó o no llegó (si aplica).
  final String? motivo;
  final DateTime? creadoEn;

  const MiAporte({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.curso,
    required this.tema,
    required this.estado,
    this.motivo,
    this.creadoEn,
  });

  factory MiAporte.desdeMapa(String id, Map<String, dynamic> m) {
    final creado = m['creadoEn'];
    return MiAporte(
      id: id,
      tipo: TipoAporte.values.firstWhere(
        (t) => t.name == m['tipo'],
        orElse: () => TipoAporte.video,
      ),
      titulo: m['titulo'] as String? ?? '',
      curso: m['curso'] as String? ?? '',
      tema: m['tema'] as String? ?? '',
      estado: EstadoAporte.desde(m['estado']),
      motivo: m['motivoTexto'] as String? ?? m['motivoCodigo'] as String?,
      creadoEn: creado is DateTime ? creado : null,
    );
  }
}

/// Un archivo que eligió el docente. [ruta] es la del teléfono (o un
/// blob: en la web); [leer] lo lee de a pedazos (para la huella).
class ArchivoElegido {
  final String nombre;
  final String ruta;
  final int bytes;
  final String tipoContenido;
  final Stream<List<int>> Function() leer;

  const ArchivoElegido({
    required this.nombre,
    required this.ruta,
    required this.bytes,
    required this.tipoContenido,
    required this.leer,
  });
}

/// Tipo de archivo según su extensión (cuando el teléfono no lo dice).
String tipoContenidoDe(String nombre) {
  final punto = nombre.lastIndexOf('.');
  final ext = punto < 0 ? '' : nombre.substring(punto + 1).toLowerCase();
  return switch (ext) {
    'mp4' || 'm4v' => 'video/mp4',
    'mov' => 'video/quicktime',
    'webm' => 'video/webm',
    '3gp' => 'video/3gpp',
    'pdf' => 'application/pdf',
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'application/octet-stream',
  };
}

/// Qué está mal con lo elegido, en palabras del docente (null: todo bien).
/// El servidor lo vuelve a revisar con los archivos reales.
String? problemaDeArchivos({
  required TipoAporte tipo,
  required List<ArchivoElegido> archivos,
  required ConfiguracionAportes config,
  int? duracionSeg,
}) {
  if (archivos.isEmpty) return 'Elige un archivo.';
  String mb(int bytes) => (bytes / 1000000).toStringAsFixed(0);
  switch (tipo) {
    case TipoAporte.video:
      final v = archivos.first;
      if (!v.tipoContenido.startsWith('video/')) return 'Eso no es un video.';
      if (v.bytes > config.maxBytesVideo) {
        return 'El video pesa más de ${mb(config.maxBytesVideo)} MB.';
      }
      if (duracionSeg != null && duracionSeg > config.maxSegVideo) {
        return 'Dura ${duracionTexto(duracionSeg)}. '
            'El máximo es ${duracionTexto(config.maxSegVideo)}.';
      }
    case TipoAporte.pdf:
      final p = archivos.first;
      if (p.tipoContenido != 'application/pdf') return 'Eso no es un PDF.';
      if (p.bytes > config.maxBytesPdf) {
        return 'El PDF pesa más de ${mb(config.maxBytesPdf)} MB.';
      }
    case TipoAporte.fotos:
      if (archivos.length > config.maxFotos) {
        return 'Son hasta ${config.maxFotos} fotos.';
      }
      for (final f in archivos) {
        if (!f.tipoContenido.startsWith('image/')) return 'Solo fotos.';
        if (f.bytes > config.maxBytesFoto) {
          return 'Una foto pesa más de ${mb(config.maxBytesFoto)} MB.';
        }
      }
  }
  return null;
}

/// Huella SHA-256 de uno o varios archivos (frena subir lo mismo dos
/// veces). El servidor no se fía de ella: es una ayuda, no un control.
Future<String> huellaDe(List<ArchivoElegido> archivos) async {
  if (archivos.length == 1) {
    return (await sha256.bind(archivos.first.leer()).first).toString();
  }
  final partes = <String>[];
  for (final a in archivos) {
    partes.add((await sha256.bind(a.leer()).first).toString());
  }
  return sha256.convert(partes.join().codeUnits).toString();
}

/// Un id nuevo (UUID v4) que genera la app: si la subida se corta, se
/// reintenta con el mismo y no gasta otra cuota.
String nuevoAporteId([Random? azar]) {
  final r = azar ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  final partes = [
    h.substring(0, 8),
    h.substring(8, 12),
    h.substring(12, 16),
    h.substring(16, 20),
    h.substring(20),
  ];
  return partes.join('-');
}

/// Lo que se manda a pedirSubidaAporte.
class PedidoSubida {
  final String aporteId;
  final TipoAporte tipo;
  final String titulo;
  final String descripcion;
  final String curso;
  final String tema;
  final int bytes;
  final int duracionSeg;
  final int fotos;
  final String hash;
  final int terminosVersion;

  const PedidoSubida({
    required this.aporteId,
    required this.tipo,
    required this.titulo,
    required this.curso,
    required this.tema,
    required this.bytes,
    required this.hash,
    required this.terminosVersion,
    this.descripcion = '',
    this.duracionSeg = 0,
    this.fotos = 0,
  });

  Map<String, Object> aMapa() => {
    'aporteId': aporteId,
    'tipo': tipo.name,
    'titulo': titulo,
    'descripcion': descripcion,
    'curso': curso,
    'tema': tema,
    'bytes': bytes,
    if (tipo == TipoAporte.video) 'duracionSeg': duracionSeg,
    if (tipo == TipoAporte.fotos) 'fotos': fotos,
    'hash': hash,
    'terminosVersion': terminosVersion,
  };
}

/// Lo que responde el servidor: dónde subir cada archivo.
class TicketSubida {
  final String aporteId;
  final List<String> rutas;
  final bool reintento;

  const TicketSubida({
    required this.aporteId,
    required this.rutas,
    required this.reintento,
  });
}

/// Un error que se le puede mostrar tal cual al docente.
class ErrorSubida implements Exception {
  final String mensaje;

  const ErrorSubida(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Pedir, subir y confirmar un aporte; y la lista del docente.
/// Un tema que pidieron los alumnos desde el scroll.
class TemaPedido {
  final String curso;
  final String tema;
  final int pedidos;

  const TemaPedido({
    required this.curso,
    required this.tema,
    required this.pedidos,
  });
}

abstract class RepositorioSubidaAportes {
  Future<TicketSubida> pedir(PedidoSubida pedido);

  /// Sube un archivo a [ruta]; [progreso] va de 0 a 1.
  Future<void> subir(
    String ruta,
    ArchivoElegido archivo,
    void Function(double progreso) progreso,
  );

  /// Devuelve el estado en que quedó (normalmente «pendiente»).
  Future<EstadoAporte> confirmar(String aporteId);

  Stream<List<MiAporte>> misAportes(String uid);

  /// Los temas más pedidos por los alumnos, de más a menos.
  Future<List<TemaPedido>> temasPedidos();
}
