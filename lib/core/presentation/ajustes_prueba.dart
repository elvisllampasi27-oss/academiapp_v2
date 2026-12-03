import 'package:flutter/material.dart';

import 'fondo_animado.dart';
import 'fondo_sol.dart';

/// Temporal: ajustes del fondo y del avatar para probarlos en el celular
/// (se cambian desde Perfil). Cuando se elijan, quedan fijos y esto se va.
class AjustesPrueba {
  final sol = ValueNotifier(EstiloSol.halo);
  final tamanoSol = ValueNotifier(0.4);
  final animacion = ValueNotifier(AnimacionFondo.ninguna);
  final tamanoAnimacion = ValueNotifier(0.6);
  final avatarConCirculo = ValueNotifier(true);

  /// Avisa cuando cambia algo del fondo.
  Listenable get fondo =>
      Listenable.merge([sol, tamanoSol, animacion, tamanoAnimacion]);

  void dispose() {
    sol.dispose();
    tamanoSol.dispose();
    animacion.dispose();
    tamanoAnimacion.dispose();
    avatarConCirculo.dispose();
  }
}

/// El fondo de la app según los ajustes: lo animado detrás y el sol encima.
class FondoDePrueba extends StatelessWidget {
  final AjustesPrueba ajustes;

  const FondoDePrueba({super.key, required this.ajustes});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ajustes.fondo,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          FondoAnimado(
            tipo: ajustes.animacion.value,
            tamano: ajustes.tamanoAnimacion.value,
          ),
          FondoSol(estilo: ajustes.sol.value, tamano: ajustes.tamanoSol.value),
        ],
      ),
    );
  }
}
