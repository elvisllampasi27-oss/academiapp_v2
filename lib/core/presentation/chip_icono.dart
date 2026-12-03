import 'package:flutter/material.dart';

/// Ícono en un cuadrito redondeado con un tinte suave de su color: marca
/// cada sección ("Tu ruta de hoy", "Para reforzar", "Seminarios"…).
class ChipIcono extends StatelessWidget {
  final Color color;
  final Widget child;
  final double tamano;

  const ChipIcono({
    super.key,
    required this.color,
    required this.child,
    this.tamano = 30,
  });

  /// Con un ícono de Material del mismo color.
  factory ChipIcono.icono(IconData icono, Color color) => ChipIcono(
    color: color,
    child: Icon(icono, size: 17, color: color),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tamano / 3),
      ),
      child: child,
    );
  }
}
