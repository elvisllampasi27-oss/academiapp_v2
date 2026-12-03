// Líquido de fondo (metabolas): bolas blancas que orbitan despacio y se
// funden entre sí, más una bola que sigue al dedo. Se dibuja en la tarjeta
// gráfica, así no carga al procesador.
#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uTamano;    // ancho y alto (píxeles lógicos)
uniform float uTiempo;   // segundos
uniform vec3 uToque;     // x, y y radio de la bola del dedo (radio 0: no hay)
uniform float uRadio;    // radio base de las bolas
uniform float uOpacidad; // 0 a 1

out vec4 fragColor;

float azar(float n) {
  return fract(sin(n * 12.9898) * 43758.5453);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float campo = 0.0;

  for (int i = 0; i < 15; i++) {
    float k = float(i);
    vec2 centro = uTamano * vec2(0.2 + 0.6 * azar(k + 1.0), 0.15 + 0.7 * azar(k + 7.0));
    float orbita = uTamano.x * (0.05 + 0.3 * azar(k + 13.0));
    float sentido = mod(k, 2.0) < 1.0 ? 1.0 : -1.0;
    float giro = uTiempo * (0.08 + 0.18 * azar(k + 19.0)) * sentido + 6.2831 * azar(k + 23.0);
    vec2 c = centro + orbita * vec2(cos(giro), sin(giro));
    float r = uRadio * (0.5 + 0.8 * azar(k + 29.0)) * (1.0 + 0.12 * sin(uTiempo * 0.9 + k));
    vec2 d = p - c;
    campo += r * r / (dot(d, d) + 1.0);
  }

  if (uToque.z > 0.0) {
    vec2 d = p - uToque.xy;
    campo += uToque.z * uToque.z / (dot(d, d) + 1.0);
  }

  // Borde suave donde el campo cruza 1: así las bolas se funden.
  float a = smoothstep(0.85, 1.15, campo) * uOpacidad;
  fragColor = vec4(a, a, a, a);
}
