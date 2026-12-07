# 11. Implementación de caché

Especificación: [`specs/014-cache-hosting`](../../specs/014-cache-hosting/spec.md).
Configuración: `firebase.json` (`hosting.headers`) y
`functions/src/comun/plan.js`. Pruebas: `tool/test/cache_hosting.test.js` y
`functions/test/plan.test.js`.

## 11.1 Dónde hay caché en Sinchi

```mermaid
flowchart LR
  C[Celular del alumno<br/>caché del navegador] -->|si no está fresco| CDN[CDN de Firebase Hosting<br/>nodo de Lima]
  CDN -->|si no lo tiene| O[Origen de Hosting]
  C -->|callable| F[Cloud Functions<br/>config en memoria 60 s]
  F -->|1 lectura por minuto| FS[(Firestore<br/>config/academia)]
  C -. Firestore SDK .-> FS
```

| Capa | Qué guarda | Cuánto | Dónde se configura |
|---|---|---|---|
| Navegador | Imágenes, fuentes, audio, video | 7 días | `firebase.json` |
| Navegador y CDN | `main.dart.js`, `canvaskit/` (lo compilado y pesado) | 1 hora | `firebase.json` |
| Navegador | HTML, JSON, CSS, `flutter_bootstrap.js`, páginas | se revalida siempre (`no-cache`) | `firebase.json` |
| CDN de Hosting | Todo lo anterior salvo `no-cache`; se limpia sola en cada despliegue | hasta el siguiente despliegue | Firebase |
| Cloud Functions | `config/academia` (precio, límites del tutor) | 60 s por instancia | `leerConfiguracion` |
| Firestore SDK (Android) | Documentos leídos | sin conexión | Firestore |

Las reglas de `firebase.json` no se pisan: cada archivo cae en una sola regla
de `Cache-Control`. Una prueba lo comprueba en cada push.

## 11.2 La historia en tres mediciones

La caché se decidió con la especificación y se **corrigió con evidencia**:
la prueba de carga (cap. 13) desmintió un supuesto del diseño.

| | 1. Antes (lo que pone Firebase) | 2. Primer diseño (`no-cache` para todo el código) | 3. Corregido (lo pesado, 1 hora) |
|---|---|---|---|
| `Cache-Control` de `main.dart.js` | `max-age=3600` | `no-cache` | `public, max-age=3600` |
| `Cache-Control` de `puma.webp` | `max-age=3600` | `public, max-age=604800` | `public, max-age=604800` |
| k6 «carga» (50 alumnos, 6,5 min): datos recibidos | 1,21 GB | **10,79 GB** | 1,35 GB |
| Hosting p95 / promedio | 23 / 6 ms | 143 / 70 ms | 94 / 50 ms |
| Revalidaciones que respondieron 304 | — | 0 % | 0 % |
| Pedidos fallidos | 0 % | 0 % | 0 % |
| Fecha | 6 dic, 22:38 | 7 dic, 00:14 | 7 dic, 08:32 |

**Por qué falló el primer diseño.** La spec suponía que con `no-cache` el
navegador pregunta «¿cambió?» y el servidor responde 304 sin cuerpo. Con
`curl -v` se comprobó lo contrario:

```
> GET /app/main.dart.js HTTP/1.1
> If-None-Match: "c545ea188de52fd193c2dd8928d32069633bf548e643f6868addd648c8c61f37"
< HTTP/1.1 200 OK
< Cache-Control: no-cache
< Etag: "c545ea188de52fd193c2dd8928d32069633bf548e643f6868addd648c8c61f37"
< X-Served-By: cache-lim-spjc1280040-LIM
< X-Cache: MISS
```

Aunque el ETag coincidía, Firebase Hosting devolvió el archivo entero, y el
nodo de la CDN en Lima no lo guardó (`MISS`). Cada visita volvía a bajar
`main.dart.js` (varios MB): de ahí los 10,79 GB.

**La corrección** (spec 014 §7, «cambio por evidencia»): lo compilado y
pesado vuelve a 1 hora y queda en la CDN y en el celular; lo liviano sigue
con `no-cache`, así una versión nueva se nota en la siguiente visita. La
prueba nueva («lo compilado y pesado: 1 hora y en la CDN») se escribió
antes del cambio, falló y luego pasó.

## 11.3 Caché en el servidor

`leerConfiguracion` guarda `config/academia` 60 segundos en la memoria de
cada instancia de Cloud Functions. El tutor, los exámenes y los pagos la
usan en cada llamada; sin caché serían una lectura de Firestore por pedido.
Un cambio en el panel (precio, límites del tutor) llega a todas las
funciones en menos de un minuto. Aportes ya hacía lo mismo con
`config/funciones` (`functions/src/aportes/configuracion.js`).

## 11.4 Cómo comprobarlo

```powershell
curl.exe -sI https://sinchi-165c8.web.app/app/main.dart.js | findstr /i "cache-control x-cache"
curl.exe -sI https://sinchi-165c8.web.app/img/puma.webp | findstr /i "cache-control etag"
```

En el navegador: DevTools → Network, recargar dos veces; las imágenes y
`main.dart.js` aparecen como *(memory cache)* o *(disk cache)*.

## 11.5 Lo que se aprendió

- Una prueba de carga no solo mide velocidad: aquí encontró una
  configuración que habría multiplicado por 9 el tráfico (y el costo).
- Flutter web no pone huella en los nombres de archivo (`main.dart.js`), así
  que no se puede usar caché «para siempre» (`immutable`). Si una versión
  futura de Flutter la pone, se podría subir a un año.
