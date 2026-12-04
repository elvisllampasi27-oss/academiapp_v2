import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// En la web el archivo elegido es una dirección blob:.
VideoPlayerController controladorLocal(String ruta) =>
    VideoPlayerController.networkUrl(Uri.parse(ruta));

Widget imagenLocal(String ruta) => Image.network(ruta, fit: BoxFit.cover);
