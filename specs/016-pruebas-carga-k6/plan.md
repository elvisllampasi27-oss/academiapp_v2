# Plan técnico: Pruebas de carga con k6

- **Especificación:** [`spec.md`](spec.md)
- **Fecha:** 2026-12-06

## 1. Resumen técnico

Cuatro scripts de k6 (`k6/humo.js`, `carga.js`, `estres.js`, `pico.js`)
comparten un mismo «alumno virtual» (`k6/lib/flujo.js`): a veces entra por
la portada, siempre abre la app (`/app/`) y consulta su examen semanal con
la función `estadoExamenSemanal`. Cada alumno tiene su propia caché de
navegador simulada. Se corren a mano desde GitHub Actions (o desde la PC) y
dejan un resumen en Markdown, el JSON completo y un reporte HTML de k6.

## 2. Contexto técnico

| Tema | Decisión |
|---|---|
| Herramienta | k6 (Grafana), JavaScript |
| Objetivo | Producción: `https://sinchi-165c8.web.app` y `https://us-central1-sinchi-165c8.cloudfunctions.net` (configurables con `BASE_URL` y `FUNCIONES_URL`) |
| Sesión | `setup()` inicia sesión una vez con la API REST de Firebase Auth (`accounts:signInWithPassword`) y reparte el token; correo y clave en `K6_CORREO` / `K6_CLAVE` |
| Caché simulada | `k6/lib/cache_navegador.js`, sin dependencias de k6: se prueba con Node |
| Resumen | `k6/lib/resumen.js` (Markdown) + `K6_WEB_DASHBOARD_EXPORT` (HTML) |
| CI | `.github/workflows/carga.yml`, solo `workflow_dispatch`, un escenario por vez |

## 3. Revisión contra la constitución

| Artículo | ¿Cumple? | Nota |
|---|---|---|
| I. La especificación manda | ✅ | Spec aclarada (§6) antes del código |
| II. Dominio sin Firebase | — | No toca la app |
| III. El servidor decide plata y notas | ✅ | Solo se llama a una función de lectura |
| IV. Reglas niegan lo no declarado | ✅ | Se usa una cuenta de estudiante normal; las reglas no cambian |
| V. Pruebas y CI verde | ✅ | La lógica del script tiene pruebas (`node --test k6/test`) que corren antes de k6 |
| VI. Fallar cerrado | ✅ | Sin cuenta, mide solo Hosting; si el login falla, la prueba se detiene |
| VII. Rastro del panel | — | No aplica |
| VIII. Pensado para el postulante | ✅ | El escenario «pico» es el sábado del examen |
| IX. Simple | ✅ | Sin servicios externos (sin k6 Cloud) |
| X. Costos bajo control | ✅ | Solo manual, ≤ 15 min por escenario, caché simulada, sin escrituras |

## 4. Diseño

### Archivos

| Archivo | Qué hace |
|---|---|
| `k6/lib/cache_navegador.js` | `antesDePedir` (usar / revalidar / pedir) y `despuesDeResponder` (guarda `ETag`, `Last-Modified` y frescura de `Cache-Control`) |
| `k6/lib/resumen.js` | Tabla Markdown con usuarios, pedidos, fallos, p95 de Hosting y de la función, caché y umbrales |
| `k6/lib/flujo.js` | `preparar` (login), `alumnoAbreSinchi` (la visita), `umbrales`, `resumir` |
| `k6/humo.js` · `carga.js` · `estres.js` · `pico.js` | Solo las etapas de cada escenario |
| `k6/test/*.test.js` | Pruebas con Node de la caché y del resumen |
| `k6/README.md` | Cómo correrlo en GitHub y en la PC |
| `.github/workflows/carga.yml` | Manual: pruebas de Node, k6, artefacto `resultados-k6-<escenario>` |
| `docs/informe/13-pruebas-carga.md` | Capítulo del informe (los números se llenan con los resultados) |

### Una visita del alumno virtual

```mermaid
sequenceDiagram
  participant VU as Alumno virtual (k6)
  participant C as Su caché
  participant H as Firebase Hosting (CDN)
  participant F as estadoExamenSemanal
  Note over VU: 10 %: celular nuevo (caché vacía)
  opt 30 %: entra por la portada
    VU->>C: / , css, imágenes
    C-->>VU: fresco → no pide
    VU->>H: o revalida (If-None-Match)
    H-->>VU: 304 / 200
  end
  VU->>C: /app/, flutter_bootstrap.js, main.dart.js
  VU->>H: lo que no esté fresco
  Note over VU: piensa 2-4 s
  VU->>F: POST {data:{}} + Bearer token
  F-->>VU: {result: {semana, publicado, …}}
  Note over VU: piensa 2-4 s
```

### Escenarios

| Script | Etapas | Duración |
|---|---|---|
| `humo.js` | 2 usuarios fijos | 1 min |
| `carga.js` | 0 → 50 en 1 min, 50 durante 5 min, baja en 30 s | 6,5 min |
| `estres.js` | 50 → 100 → 150 → 200, cada escalón 1 min de subida y 1 min fijo | 8,5 min |
| `pico.js` | 10 durante 30 s, salto a 150 en 30 s, 1 min fijo, baja en 30 s | 2,5 min |

## 5. Estrategia de pruebas

| Nivel | Qué | Dónde |
|---|---|---|
| Unitaria | Caché simulada (fresco, revalidar, no-cache, 304, mayúsculas de cabeceras) y resumen | `k6/test/`, `node --test` |
| Humo | El script entero contra producción con 2 usuarios | `humo.js` (primero siempre) |
| Carga, estrés, pico | Las mediciones | `carga.js`, `estres.js`, `pico.js` |

## 6. Despliegue

Nada. Elvis crea la cuenta de prueba en la app y guarda `K6_CORREO` y
`K6_CLAVE` como secretos del repositorio.
