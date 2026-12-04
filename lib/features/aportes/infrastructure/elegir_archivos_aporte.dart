import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/aporte.dart';
import '../domain/subida_aporte.dart';

/// Abre el selector del sistema (sin pedir permisos amplios de
/// almacenamiento) y devuelve lo elegido; vacío si el docente cancela.
/// Las fotos salen ya reducidas (1600 px, calidad 80): pesan poco.
Future<List<ArchivoElegido>> elegirArchivosAporte(
  TipoAporte tipo, {
  bool camara = false,
  int maxSegVideo = 180,
  int maxFotos = 10,
}) async {
  final picker = ImagePicker();
  final List<XFile> elegidos;
  switch (tipo) {
    case TipoAporte.video:
      final video = await picker.pickVideo(
        source: camara ? ImageSource.camera : ImageSource.gallery,
        maxDuration: Duration(seconds: maxSegVideo),
      );
      elegidos = video == null ? [] : [video];
    case TipoAporte.pdf:
      final pdf = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'PDF',
            extensions: ['pdf'],
            mimeTypes: ['application/pdf'],
          ),
        ],
      );
      elegidos = pdf == null ? [] : [pdf];
    case TipoAporte.fotos:
      elegidos = await picker.pickMultiImage(
        maxWidth: 1600,
        imageQuality: 80,
        limit: maxFotos,
      );
  }
  return [for (final x in elegidos) await _archivo(x)];
}

Future<ArchivoElegido> _archivo(XFile x) async {
  final mime = x.mimeType ?? '';
  return ArchivoElegido(
    nombre: x.name,
    ruta: x.path,
    bytes: await x.length(),
    tipoContenido: mime.isEmpty ? tipoContenidoDe(x.name) : mime,
    leer: x.openRead,
  );
}
