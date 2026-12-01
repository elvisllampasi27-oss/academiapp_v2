import 'package:flutter/material.dart';

import '../core/presentation/esfera_de_puntos.dart';
import 'tema_panel.dart';

/// Logo del panel: una esfera de puntos dorados que gira despacio (la misma
/// que el ícono del tutor en la app). Si el sistema pide reducir
/// animaciones, queda quieta.
class LogoPuntos extends StatelessWidget {
  final double tamano;
  final int puntos;

  const LogoPuntos({super.key, this.tamano = 36, this.puntos = 110});

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    return EsferaDePuntos(
      tamano: tamano,
      puntos: puntos,
      atras: p.dorado.last,
      adelante: p.dorado.first,
    );
  }
}
