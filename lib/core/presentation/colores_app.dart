import 'package:flutter/painting.dart';

/// Paleta de la app del estudiante: fondo negro, contenido en blanco y
/// grises. Cada sección tiene su color de chakra (sin rojo ni amarillo):
/// lo llevan su botón en la barra y la red del fondo. Naranja y celeste se
/// mantienen con significado (reforzar / incorrecta y profundizar /
/// correcta).
abstract final class ColoresApp {
  static const fondo = Color(0xFF0A0A0A);
  static const texto = Color(0xFFF4F4F5);
  static const apagado = Color(0xFFA1A1AA);
  static const tenue = Color(0xFF8B8B95);

  /// Acento (lo elegido, lo destacado): blanco, ya no amarillo.
  static const acento = Color(0xFFF4F4F5);
  static const naranja = Color(0xFFFF8A5B);
  static const celeste = Color(0xFF7CC4FF);

  /// Color de cada sección (chakras): corazón, garganta, sacro, tercer ojo
  /// y corona.
  static const inicio = Color(0xFF4ADE80);
  static const cursos = Color(0xFF60A5FA);
  static const examenes = Color(0xFFFB923C);
  static const progreso = Color(0xFF818CF8);
  static const perfil = Color(0xFFC084FC);

  /// Dorado de la esfera del tutor (avatares de constelación).
  static const dorado = Color(0xFFD98A3D);
  static const doradoClaro = Color(0xFFF2C487);

  /// Paneles translúcidos planos (sin desenfoque: rápidos en gama baja).
  static const panel = Color(0x0DFFFFFF);
  static const borde = Color(0x1AFFFFFF);
  static const bordeFuerte = Color(0x38FFFFFF);
  static const barra = Color(0xEB16171C);
}
