import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../domain/subida_aporte.dart';

/// En el teléfono se sube desde el archivo, sin cargarlo entero en memoria
/// (un video puede pesar cientos de MB).
Future<UploadTask> iniciarSubida(Reference ref, ArchivoElegido archivo) async {
  return ref.putFile(
    File(archivo.ruta),
    SettableMetadata(contentType: archivo.tipoContenido),
  );
}
