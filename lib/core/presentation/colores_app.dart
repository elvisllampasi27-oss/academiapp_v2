import 'package:flutter/painting.dart';

/// Paleta de la app del estudiante: fondo negro con el sol de fondo y
/// contenido en blanco y grises. Solo los botones de la barra llevan color
/// (uno por sección, los de la app anterior); naranja y celeste se
/// mantienen con significado (reforzar / incorrecta y profundizar /
/// correcta).
abstract final class ColoresApp {
  static const fondo = Color(0xFF0A0A0A);
  static const texto = Color(0xFFF4F4F5);
  static const apagado = Color(0xFFA1A1AA);
  static const tenue = Color(0xFF8B8B95);

  static const ambar = Color(0xFFF2C14E);
  static const naranja = Color(0xFFFF8A5B);
  static const celeste = Color(0xFF7CC4FF);

  /// Color del botón de cada sección en la barra (los de la app anterior;
  /// Inicio, el dorado de la marca).
  static const inicio = Color(0xFFFFB800);
  static const cursos = Color(0xFF22C55E);
  static const examenes = Color(0xFFF97316);
  static const progreso = Color(0xFF3B82F6);
  static const perfil = Color(0xFFA855F7);

  /// Dorado de la esfera del tutor (avatares de constelación).
  static const dorado = Color(0xFFD98A3D);
  static const doradoClaro = Color(0xFFF2C487);

  /// Paneles translúcidos planos (sin desenfoque: rápidos en gama baja).
  static const panel = Color(0x0DFFFFFF);
  static const borde = Color(0x1AFFFFFF);
  static const bordeFuerte = Color(0x38FFFFFF);
  static const barra = Color(0xEB16171C);
}
