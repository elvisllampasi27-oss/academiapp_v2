import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'vidrio_liquido.dart';

/// Panel de vidrio que entra desde la derecha (el Drawer de Material). Lo
/// usa el Perfil: se abre tocando el avatar de Inicio y se cierra con la X,
/// tocando fuera o deslizándolo a la derecha. No se abre arrastrando desde
/// el borde, para no chocar con el gesto de «atrás» de Android.
class PanelLateral extends StatelessWidget {
  final Widget child;

  const PanelLateral({super.key, required this.child});

  /// Ancho: casi toda la pantalla en un celular, sin pasar de 380.
  static double anchoPara(double pantalla) => math.min(pantalla * 0.88, 380);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: anchoPara(MediaQuery.sizeOf(context).width),
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: VidrioLiquido(
        radio: const BorderRadius.horizontal(left: Radius.circular(28)),
        // Un velo oscuro bajo el vidrio: el texto se lee sobre cualquier
        // fondo.
        child: ColoredBox(
          color: const Color(0xB80A0A0A),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 8, 8, 0),
                    child: IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close),
                      onPressed: () => Scaffold.of(context).closeEndDrawer(),
                    ),
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
