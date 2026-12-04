import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Reproductor de un video del teléfono (vista previa antes de subir).
VideoPlayerController controladorLocal(String ruta) =>
    VideoPlayerController.file(File(ruta));

/// Una foto del teléfono.
Widget imagenLocal(String ruta) => Image.file(File(ruta), fit: BoxFit.cover);
