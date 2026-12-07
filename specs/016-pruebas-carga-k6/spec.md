# Especificación: Pruebas de carga con k6

- **Id:** `016-pruebas-carga-k6` · **Rama:** `feat/016-pruebas-carga-k6`
- **Estado:** implementada (6 dic 2026): humo, carga, pico y estrés en verde; resultados en `docs/informe/13-pruebas-carga.md`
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

## 6. Aclaraciones al planificar (6 dic 2026)

Cambios hechos **en la especificación antes del código** (constitución, art. I):

1. **El usuario virtual se comporta como un navegador con caché.** Guarda lo
   que descargó y respeta `Cache-Control` y `ETag`: si un archivo sigue
   fresco no lo vuelve a pedir; si no, lo revalida (`If-None-Match` → 304).
   Así se mide lo que pasa de verdad un sábado (casi todos ya abrieron la
   app antes) y además se comprueba la caché (criterio 11). En cada visita,
   un 10 % de los usuarios llega con el celular «vacío» (primera vez).
2. **La función medida es `estadoExamenSemanal`.** Es lo primero que pide la
   app al abrir Exámenes el sábado, solo lee (unas 6 lecturas de Firestore) y
   no escribe nada (RNF-016-4).
3. **Una cuenta de prueba compartida.** Todos los usuarios virtuales usan el
   token de la misma cuenta (creada por Elvis en la app; la clave va como
   secreto de GitHub, nunca en el repositorio). Sin cuenta, la prueba mide
   solo Hosting.
4. **Solo a mano.** El workflow de k6 nunca corre solo (ni en cada push): se
   lanza desde Actions eligiendo el escenario, uno a la vez.
5. **Umbrales por escenario.** Humo y carga usan los de §4 (deben pasar).
   Estrés y pico buscan el límite: sus umbrales son más amplios (fallos
   < 5 %, Hosting p95 < 1500 ms, función p95 < 3000 ms) y si se cruzan es un
   hallazgo para el informe, no un error del script.
6. **Costo estimado** de correr los 4 escenarios una vez: menos de 5 GB de
   Hosting y menos de 100 000 lecturas de Firestore (centavos de dólar).
