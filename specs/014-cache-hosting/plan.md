# Plan técnico: Caché de la web y del servidor

- **Especificación:** [`spec.md`](spec.md)
- **Fecha:** 2026-12-06

## 1. Resumen técnico

Dos capas de caché:

1. **Navegador + CDN (Firebase Hosting):** cabeceras `Cache-Control` en
   `firebase.json` según el tipo de archivo. Hosting ya sirve todo desde su
   CDN global con compresión y ETag.
2. **Servidor (Cloud Functions):** copia en memoria de `config/academia`
   durante 60 s por instancia, como ya hacía Aportes con `config/funciones`.

```mermaid
flowchart LR
  N[Navegador] -->|1. ¿lo tengo y no venció?| BC[(Caché del navegador)]
  N -->|2. pide o revalida con ETag| CDN[CDN de Firebase Hosting]
  CDN -->|200 o 304| N
  N -->|callable| F[Cloud Function]
  F -->|¿config < 60 s?| MC[(Memoria de la instancia)]
  F -->|si no| FS[(Firestore config/academia)]
```

## 2. Política de caché

| Qué | Patrón (`firebase.json`) | Cache-Control | Por qué |
|---|---|---|---|
| Imágenes, fuentes, audio, video | `**/*.@(png\|jpg\|jpeg\|webp\|gif\|svg\|ico\|woff\|woff2\|ttf\|otf\|mp3\|mp4)` | `public, max-age=604800` | Pesan y casi no cambian |
| Código y manifiestos | `**/*.@(html\|js\|mjs\|json\|wasm\|bin\|css)` | `no-cache` | Flutter no pone huella en los nombres; con ETag la revalidación cuesta un `304` |
| Páginas sin extensión | `/`, `/app/`, `/admin/`, `/premium/`, legales | `no-cache` | Son `index.html` |
| Figuras de exámenes y temas | `/examenes/**`, `/temas/**` | (solo CORS) | El tiempo lo pone la regla por tipo |

Las reglas **no se superponen** en `Cache-Control`: la documentación de
Hosting dice que las reglas se aplican en orden, pero no cuál gana si dos
ponen la misma cabecera. La prueba lo garantiza.

## 3. Revisión contra la constitución

| Artículo | ¿Cumple? | Nota |
|---|---|---|
| I. La especificación manda | ✅ | Spec ajustada al planificar (§6 de la spec) |
| II. Dominio sin Firebase | ✅ | No toca `lib/` |
| III. El servidor decide | ✅ | La caché es de lectura; las escrituras siguen igual |
| IV. Reglas | ✅ | Sin cambios |
| V. Pruebas y CI | ✅ | `tool/test/cache_hosting.test.js`, `functions/test/plan.test.js` |
| VI. Fallar cerrado | ✅ | Ante la duda, `no-cache` (nunca contenido viejo) |
| VII. Rastro | ✅ | — |
| VIII. Postulante | ✅ | Menos datos móviles en cada visita |
| IX. Simple | ✅ | Solo configuración y un `WeakMap` |
| X. Costos | ✅ | Menos lecturas de `config/academia` y menos tráfico de Hosting |

## 4. Archivos

| Archivo | Cambio |
|---|---|
| `firebase.json` | `hosting.headers` |
| `functions/src/comun/plan.js` | `leerConfiguracion(db, ahoraMs)` con caché de 60 s |
| `tool/test/cache_hosting.test.js` | nuevo |
| `functions/test/plan.test.js` | 4 pruebas nuevas |

## 5. Verificación después del despliegue

```powershell
curl.exe -sI https://sinchi-165c8.web.app/img/puma.webp | findstr /i cache-control
curl.exe -sI https://sinchi-165c8.web.app/app/main.dart.js | findstr /i "cache-control etag"
```

Y en Chrome → DevTools → Network, segunda carga de `/app/`: columna *Size*
con «(disk cache)» o `304`. Captura para el informe (cap. 11).
