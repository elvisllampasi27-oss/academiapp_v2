# Especificación: Pruebas de carga con k6

- **Id:** `016-pruebas-carga-k6` · **Rama:** `feat/016-pruebas-carga-k6`
- **Estado:** aprobada (SDD: escrita antes del código, 6 dic 2026)
- **Pedido original:** «Saber cuántos postulantes aguanta Sinchi a la vez, sobre todo el sábado del examen.»

## 1. Contexto y problema

El momento crítico es el **sábado**: muchos alumnos abren el examen semanal
a la misma hora. Hay que medir cómo responden Hosting (carga de la app) y
las Cloud Functions (con `maxInstances: 10`) antes de abrir al público, sin
generar costos fuera de control.

## 2. Escenarios

| Id | Escenario | Carga | Objetivo |
|---|---|---|---|
| K6-1 | Humo (*smoke*) | 1-2 usuarios, 1 min | Comprobar que los scripts y el sistema funcionan |
| K6-2 | Carga normal | Subir a 50 usuarios virtuales, sostener 5 min | Comportamiento de un día normal |
| K6-3 | Estrés | Subir por escalones hasta 200 usuarios | Dónde empieza a degradarse |
| K6-4 | Pico del sábado | De 0 a 150 usuarios en 30 s | El arranque del examen semanal |

Qué se pide en cada iteración (lo que hace un alumno al abrir la app):
portada `/`, `index.html` y `main.dart.js` de `/app/`, y una función
*callable* liviana con un usuario de prueba.

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-016-1 | Tener un script k6 por escenario en `k6/`, con la URL base configurable por variable de entorno |
| RF-016-2 | Obtener el token de un usuario de prueba por la API REST de Firebase Auth, sin guardar contraseñas en git |
| RF-016-3 | Guardar los resultados (resumen JSON y una tabla) en `k6/resultados/` para el informe |

## 4. Requisitos no funcionales (umbrales k6)

| Id | Métrica | Umbral |
|---|---|---|
| RNF-016-1 | `http_req_failed` | < 1 % en K6-1 y K6-2 |
| RNF-016-2 | `http_req_duration` p(95) de Hosting | < 800 ms |
| RNF-016-3 | `http_req_duration` p(95) de la función | < 1500 ms en K6-2 |
| RNF-016-4 | Costo | Ninguna prueba supera 15 minutos ni escribe datos en Firestore |

## 5. Fuera de alcance

- Probar Gemini o Culqi bajo carga (tienen cuotas y costo propios).
- Pruebas de carga del examen escribiendo intentos reales.
