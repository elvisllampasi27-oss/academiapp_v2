import 'package:flutter/material.dart';

import 'animaciones.dart' show sinAnimaciones;

/// Centro en pantalla del widget que tiene [llave] (null si no está
/// dibujado).
Offset? centroEnPantalla(GlobalKey llave) {
  final caja = llave.currentContext?.findRenderObject();
  if (caja is! RenderBox || !caja.attached || !caja.hasSize) return null;
  return caja.localToGlobal(caja.size.center(Offset.zero));
}

/// Alineación que deja quieto [punto] al escalar algo que ocupa toda la
/// [pantalla]: escalar hacia 0 lo junta en ese punto.
Alignment alineacionDesde(Offset punto, Size pantalla) {
  if (pantalla.isEmpty) return Alignment.center;
  return Alignment(
    (punto.dx / pantalla.width * 2 - 1).clamp(-1.0, 1.0),
    (punto.dy / pantalla.height * 2 - 1).clamp(-1.0, 1.0),
  );
}

/// Efecto zoom de una ventana: al abrirse crece desde [origen] y al
/// cerrarse se encoge de vuelta hacia él. Sin [origen], o si el sistema
/// pide reducir animaciones, solo aparece y desaparece.
class TransicionZoom extends StatelessWidget {
  final Animation<double> animacion;
  final Offset? origen;
  final Widget child;

  /// Tamaño inicial (la ventana arranca casi del tamaño del ícono).
  static const escalaInicial = 0.06;

  const TransicionZoom({
    super.key,
    required this.animacion,
    required this.origen,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final origen = this.origen;
    if (origen == null || sinAnimaciones(context)) {
      return FadeTransition(opacity: animacion, child: child);
    }
    return FadeTransition(
      // Se ve casi enseguida al abrir y se apaga al final al cerrar, cuando
      // ya está chiquita sobre el ícono.
      opacity: CurvedAnimation(
        parent: animacion,
        curve: const Interval(0, 0.4),
      ),
      child: ScaleTransition(
        alignment: alineacionDesde(origen, MediaQuery.sizeOf(context)),
        scale: Tween(begin: escalaInicial, end: 1.0).animate(
          CurvedAnimation(
            parent: animacion,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: child,
      ),
    );
  }
}
