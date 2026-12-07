# Especificación: Caché de la web y del servidor

- **Id:** `014-cache-hosting` · **Rama:** `feat/014-cache-hosting`
- **Estado:** implementada (spec 6 dic 2026; ajustada al planificar, ver §6)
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
| RF-014-1 | Imágenes, fuentes, audio y video (`png, jpg, jpeg, webp, gif, svg, ico, woff, woff2, ttf, otf, mp3, mp4`): `public, max-age=604800` (7 días) |
| RF-014-2 | Código y puntos de entrada (`html, js, mjs, json, wasm, bin`, y las rutas sin extensión como `/app/`): `no-cache` — el navegador guarda la copia y pregunta con ETag; si no cambió recibe `304` sin volver a bajarla |
| RF-014-3 | Mantener `/examenes/**` y `/temas/**` con 7 días y CORS abierto |
| RF-014-4 | Cachear en memoria la configuración de la academia (`config/academia`) en Functions por 60 s por instancia |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito medible |
|---|---|---|
| RNF-014-1 | Rendimiento | En la segunda carga, más del 80 % de los bytes no se vuelven a bajar (caché o `304`; medido con DevTools) |
| RNF-014-2 | Exactitud | Una versión nueva se ve a más tardar en la siguiente recarga |
| RNF-014-3 | Verificable | Una prueba revisa `firebase.json` y falla si un punto de entrada queda con caché larga |

## 5. Fuera de alcance

- CDN externa (Cloudflare); Firebase Hosting ya sirve desde una CDN global.
- Caché offline completa de Firestore en la web.

## 6. Cambios al planificar

- Se descartó `max-age` de un año con `immutable` para el código: Flutter no
  pone huella en los nombres (`main.dart.js`, `AssetManifest.bin`), así que
  una caché larga mostraría versiones viejas mezcladas. Se usa `no-cache` +
  ETag: igual de rápido en bytes, nunca viejo.
- Imágenes y fuentes: 7 días (no un año), porque `puma.webp` y otras no
  cambian de nombre si se actualizan.

## 7. Cambio por evidencia (7 dic 2026, después de desplegar)

La prueba de carga (spec 016) repetida con esta configuración mostró que el
supuesto de §6 («`no-cache` + ETag: igual de rápido en bytes») **no se cumple
en Firebase Hosting** para los archivos grandes:

| Medición | Antes (`max-age=3600`) | Con `no-cache` |
|---|---|---|
| k6 «carga»: datos recibidos | 1,21 GB | 10,79 GB |
| k6 «carga»: revalidaciones con 304 | — | 0 % |
| k6 «carga»: Hosting p95 | 23 ms | 143 ms |

Con `curl -v`, enviando el mismo ETag entre comillas, Hosting respondió
`200 OK` con el archivo entero y `X-Cache: MISS` (nodo de Lima): con
`no-cache` la CDN no guarda el archivo y el servidor de origen no responde 304.

Decisión: `main.dart.js` (y `.mjs`/`.wasm`) y `canvaskit/` vuelven a
`public, max-age=3600` (lo que pedía RF-014-3 al principio): quedan en la CDN
y en el celular 1 hora. Lo liviano (HTML, JSON, CSS, `flutter_bootstrap.js` y
los JS de las páginas) sigue con `no-cache`. Una versión nueva llega a todos
en menos de una hora.

## 8. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, CA-1.3, RF-014-1, RF-014-3 | `firebase.json` (`hosting.headers`) | `tool/test/cache_hosting.test.js` (incluye «lo compilado y pesado: 1 hora») |
| CA-1.2, RF-014-2, RNF-014-3 | `firebase.json` | `tool/test/cache_hosting.test.js` |
| CA-2.1, RF-014-4 | `functions/src/comun/plan.js` | `functions/test/plan.test.js` |
| RNF-014-1 | — | medición con DevTools (informe, cap. 11) |
