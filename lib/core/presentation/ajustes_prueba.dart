import 'package:flutter/material.dart';

import 'fondo_liquido.dart';

/// Imágenes de fondo (todas propias: el puma de Sinchi o dibujos hechos
/// para la app). Ya vienen oscuras y algo borrosas para leer encima.
enum ImagenFondo {
  puma('Puma', 'assets/fondos/puma.jpg'),
  lineas('Líneas', 'assets/fondos/lineas.jpg'),
  roca('Roca', 'assets/fondos/roca.jpg'),
  montanas('Montañas', 'assets/fondos/montanas.jpg'),
  ninguna('Negro', null);

  final String nombre;
  final String? ruta;

  const ImagenFondo(this.nombre, this.ruta);
}

/// Temporal: ajustes del fondo y del avatar para probarlos en el celular
/// (se cambian desde Perfil). Cuando se elijan, quedan fijos y esto se va.
class AjustesPrueba {
  final imagen = ValueNotifier(ImagenFondo.puma);
  final liquido = ValueNotifier(true);
  final avatarConCirculo = ValueNotifier(false);

  /// Dónde está el dedo sobre la pantalla (para el líquido).
  final toque = ValueNotifier<Offset?>(null);

  /// Avisa cuando cambia algo del fondo.
  Listenable get fondo => Listenable.merge([imagen, liquido]);

  void dispose() {
    imagen.dispose();
    liquido.dispose();
    avatarConCirculo.dispose();
    toque.dispose();
  }
}

/// El fondo de la app: la imagen y, encima, el líquido blanco.
class FondoDePrueba extends StatelessWidget {
  final AjustesPrueba ajustes;

  const FondoDePrueba({super.key, required this.ajustes});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ajustes.fondo,
      builder: (context, _) {
        final ruta = ajustes.imagen.value.ruta;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (ruta != null)
              Image.asset(
                ruta,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            if (ajustes.liquido.value) FondoLiquido(toque: ajustes.toque),
          ],
        );
      },
    );
  }
}
