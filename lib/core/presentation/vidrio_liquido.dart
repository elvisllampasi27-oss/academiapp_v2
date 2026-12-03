import 'dart:ui';

import 'package:flutter/material.dart';

/// Vidrio líquido (como los paneles de iOS): deja ver el fondo difuminado,
/// con un brillo suave en diagonal y un borde fino de luz. Para la barra de
/// abajo y las ventanas que aparecen encima.
class VidrioLiquido extends StatelessWidget {
  final Widget child;
  final BorderRadius radio;
  final EdgeInsetsGeometry? padding;

  const VidrioLiquido({
    super.key,
    required this.child,
    required this.radio,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: radio,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radio,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x21FFFFFF),
                Color(0x0AFFFFFF),
                Color(0x08FFFFFF),
              ],
              stops: [0, 0.38, 1],
            ),
            border: Border.all(color: const Color(0x38FFFFFF), width: 0.6),
          ),
          child: child,
        ),
      ),
    );
  }
}
