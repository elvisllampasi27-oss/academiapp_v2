# Especificación: Caché de la web y del servidor

- **Id:** `014-cache-hosting` · **Rama:** `feat/014-cache-hosting`
- **Estado:** aprobada (SDD: escrita antes del código, 6 dic 2026)
- **Pedido original:** «Que la app cargue rápido con datos móviles y que no se descargue lo mismo cada vez.»

## 1. Contexto y problema

La app web de Flutter pesa varios MB (`main.dart.js`, `canvaskit`, fuentes).
Hoy solo `/examenes/**` y `/temas/**` tienen `Cache-Control`; el resto usa lo
que Firebase Hosting pone por defecto (sin caché larga en el navegador). Con
datos móviles en Ayacucho, cada visita descarga de nuevo lo pesado.

## 2. Historias de usuario

### HU-1 · Segunda visita rápida (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | ya abrí la app una vez | la abro de nuevo | imágenes, fuentes y `canvaskit` vienen de la caché del navegador |
| CA-1.2 | se publicó una versión nueva | abro la app | veo la versión nueva (el `index.html`, `flutter_bootstrap.js`, `version.json` y el *service worker* no se quedan viejos) |
| CA-1.3 | — | pido cualquier archivo | Hosting lo sirve desde su CDN con compresión |

### HU-2 · Menos lecturas repetidas en el servidor (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | una función lee la configuración (`config/academia`) muchas veces seguidas | — | la lee una vez por minuto por instancia, como ya hace Aportes con `config/funciones` |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-014-1 | Archivos con versión o que casi no cambian (imágenes, fuentes, `canvaskit/`, `assets/`): `public, max-age=31536000, immutable` o al menos 30 días |
| RF-014-2 | Puntos de entrada (`index.html`, `flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json`, `manifest.json`): `no-cache` (se revalidan siempre) |
| RF-014-3 | `main.dart.js`: caché corta con revalidación (`max-age=3600`) porque su nombre no cambia entre versiones |
| RF-014-4 | Mantener las reglas existentes de `/examenes/**` y `/temas/**` |
| RF-014-5 | Cachear en memoria la configuración de la academia en Functions por 60 s |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito medible |
|---|---|---|
| RNF-014-1 | Rendimiento | En la segunda carga, más del 80 % de los bytes vienen de caché (medido con DevTools) |
| RNF-014-2 | Exactitud | Una versión nueva se ve a más tardar en la siguiente recarga |
| RNF-014-3 | Verificable | Una prueba revisa `firebase.json` y falla si un punto de entrada queda con caché larga |

## 5. Fuera de alcance

- CDN externa (Cloudflare); Firebase Hosting ya sirve desde una CDN global.
- Caché offline completa de Firestore en la web.
