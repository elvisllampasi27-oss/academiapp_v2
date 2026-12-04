import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../domain/subida_aporte.dart';

/// En la web no hay rutas de archivo: se lee y se sube de una vez.
Future<UploadTask> iniciarSubida(Reference ref, ArchivoElegido archivo) async {
  final bytes = BytesBuilder(copy: false);
  await for (final pedazo in archivo.leer()) {
    bytes.add(pedazo);
  }
  return ref.putData(
    bytes.takeBytes(),
    SettableMetadata(contentType: archivo.tipoContenido),
  );
}
