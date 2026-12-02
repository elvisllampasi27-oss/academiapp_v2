import 'package:flutter/painting.dart';

/// Paleta de la app del estudiante (diseño "vidrio oscuro").
/// Cada sección tiene su color (Inicio verde, Cursos azul, Exámenes
/// amarillo, Progreso índigo, Perfil violeta); naranja y celeste se
/// mantienen con significado (reforzar / incorrecta y profundizar /
/// correcta).
abstract final class ColoresApp {
  static const fondo = Color(0xFF0B0C10);
  static const texto = Color(0xFFF4F4F5);
  static const apagado = Color(0xFFA1A1AA);
  static const tenue = Color(0xFF8B8B95);

  static const ambar = Color(0xFFF2C14E);
  static const naranja = Color(0xFFFF8A5B);
  static const celeste = Color(0xFF7CC4FF);

  /// Un color por sección (inspirados en los chakras): la barra, el fondo
  /// de aurora y los íconos de cada pestaña usan el suyo.
  static const inicio = Color(0xFF5EE6A0);
  static const cursos = Color(0xFF6AB8FF);
  static const examenes = Color(0xFFF2C14E);
  static const progreso = Color(0xFF9D9BFF);
  static const perfil = Color(0xFFC79BFF);

  /// Dorado de la esfera del tutor (avatares de constelación).
  static const dorado = Color(0xFFD98A3D);
  static const doradoClaro = Color(0xFFF2C487);

  /// Paneles translúcidos planos (sin desenfoque: rápidos en gama baja).
  static const panel = Color(0x0DFFFFFF);
  static const borde = Color(0x1AFFFFFF);
  static const bordeFuerte = Color(0x38FFFFFF);
  static const barra = Color(0xEB16171C);
}
