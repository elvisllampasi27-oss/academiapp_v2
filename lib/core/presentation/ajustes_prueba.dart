import 'package:flutter/material.dart';

import 'fondo_plexo.dart';

/// Fondos para probar: la red de puntos (en tres formas) o una imagen del
/// puma de Sinchi (ya viene oscura y algo borrosa para leer encima).
enum FondoApp {
  ola('Red ola', plexo: FormaPlexo.ola),
  nube('Red nube', plexo: FormaPlexo.nube),
  dispersa('Red dispersa', plexo: FormaPlexo.dispersa),
  puma('Puma', ruta: 'assets/fondos/puma.jpg'),
  lineas('Líneas', ruta: 'assets/fondos/lineas.jpg'),
  negro('Negro');

  final String nombre;
  final FormaPlexo? plexo;
  final String? ruta;

  const FondoApp(this.nombre, {this.plexo, this.ruta});
}

/// Temporal: ajustes del fondo y del avatar para probarlos en el celular
/// (se cambian desde Perfil). Cuando se elijan, quedan fijos y esto se va.
class AjustesPrueba {
  final fondo = ValueNotifier(FondoApp.ola);
  final color = ValueNotifier(ColorPlexo.animado);
  final avatarConCirculo = ValueNotifier(false);

  /// Avisa cuando cambia algo del fondo.
  Listenable get cambiosDelFondo => Listenable.merge([fondo, color]);

  void dispose() {
    fondo.dispose();
    color.dispose();
    avatarConCirculo.dispose();
  }
}

/// El fondo de la app según los ajustes.
class FondoDePrueba extends StatelessWidget {
  final AjustesPrueba ajustes;

  const FondoDePrueba({super.key, required this.ajustes});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ajustes.cambiosDelFondo,
      builder: (context, _) {
        final fondo = ajustes.fondo.value;
        final forma = fondo.plexo;
        final ruta = fondo.ruta;
        if (forma != null) {
          return FondoPlexo(forma: forma, color: ajustes.color.value);
        }
        if (ruta != null) {
          return Image.asset(
            ruta,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
