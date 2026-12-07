# 13. Pruebas de carga con k6

Especificación: [`specs/016-pruebas-carga-k6`](../../specs/016-pruebas-carga-k6/spec.md)
(spec → plan → tareas → pruebas → código). Scripts: [`k6/`](../../k6/README.md).

## 13.1 Qué se quiere saber

Cuántos postulantes aguanta Sinchi a la vez, sobre todo el **sábado**,
cuando se abre el examen semanal y muchos entran al mismo tiempo. Se mide
lo que el alumno siente: cuánto tarda en cargar la app (Firebase Hosting) y
cuánto tarda el servidor en responder su examen (Cloud Functions).

## 13.2 Cómo se simula a un alumno

```mermaid
flowchart LR
  A[Alumno virtual] -->|30 % de las visitas| P[Portada<br/>/, css, imagen]
  A -->|70 %| APP[App<br/>/app/, flutter_bootstrap.js,<br/>main.dart.js]
  P --> APP
  APP -->|piensa 2-4 s| F[estadoExamenSemanal<br/>con su token]
  C[(Su caché de navegador<br/>fresco: no pide<br/>vencido: revalida → 304)] -.- P
  C -.- APP
```

- Cada usuario virtual guarda lo que descargó y respeta `Cache-Control` y
  `ETag`, como un navegador. En cada visita, un 10 % llega con el celular
  vacío (primera vez).
- Entre paso y paso «piensa» de 2 a 4 segundos.
- La función medida, `estadoExamenSemanal`, es lo primero que pide la app
  al abrir Exámenes; solo lee de Firestore.
- Todo corre desde GitHub Actions (servidores en EE. UU., cerca de
  `us-central1`) y, para comparar, la prueba de humo desde Ayacucho.

## 13.3 Escenarios y umbrales

| Escenario | Usuarios | Umbrales (deben cumplirse) |
|---|---|---|
| Humo | 2 durante 1 min | fallos < 1 %, Hosting p95 < 800 ms, función p95 < 1500 ms |
| Carga | 0 → 50, 5 min sostenido | los mismos |
| Pico (sábado) | 10 → 150 en 30 s | fallos < 5 %, Hosting p95 < 1500 ms, función p95 < 3000 ms |
| Estrés | 50 → 100 → 150 → 200 | los mismos que pico; cruzarlos marca el límite |

*p95: el 95 % de los pedidos tardó menos que ese valor.*

## 13.4 Resultados

> Se completan con las tablas que genera cada ejecución (Summary de la
> ejecución en Actions o `k6/resultados/<escenario>.md`) y una captura del
> reporte HTML.

| Escenario | Usuarios máx. | Pedidos/s | Fallos | Hosting p95 | Función p95 | 304 en revalidaciones | ¿Umbrales? |
|---|---|---|---|---|---|---|---|
| Humo (EE. UU.) | | | | | | | |
| Humo (Ayacucho) | | | | | | | |
| Carga | | | | | | | |
| Pico | | | | | | | |
| Estrés | | | | | | | |

## 13.5 Análisis

> Se escribe con los números: dónde empezó a subir el p95, si aparecieron
> errores 429/503 de Functions (límite `maxInstances: 10`), cuánto ahorró la
> caché y qué cambiar (subir `maxInstances`, `minInstances: 1` el sábado para
> evitar arranques en frío, más caché en Hosting).

## 13.6 Límites de la prueba

- Una sola cuenta de prueba para todos los usuarios virtuales: Firestore lee
  siempre los mismos documentos (en la realidad serían distintos).
- No se prueban la IA (Gemini) ni los pagos (Culqi): tienen cuotas y costo
  propios.
- No se escribe nada: el envío del examen bajo carga queda fuera (spec 016,
  §5).
