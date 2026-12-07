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

## 13.4 Resultados (6 de diciembre de 2026, desde GitHub Actions)

Las cuatro ejecuciones se lanzaron a mano desde **Actions → Carga (k6)**,
contra producción, antes de aplicar la configuración de caché del cap. 11.
Cada una deja su tabla en el *Summary* de la ejecución y el artefacto
`resultados-k6-<escenario>` (Markdown, JSON y reporte HTML con gráficos).

| Escenario | Usuarios máx. | Visitas | Pedidos (por s) | Fallos | Hosting p95 / prom. | Función p95 / prom. | Archivos servidos desde la caché | Datos recibidos | Duración | Umbrales |
|---|---|---|---|---|---|---|---|---|---|---|
| Humo | 2 | 18 | 43 (0,7) | 0 % | 260 / 61 ms | 178 / 114 ms | 45 | 22,6 MB | 1 min 4 s | ✅ 4 de 4 |
| Carga | 50 | 2494 | 3926 (9,8) | 0 % | 23 / 6 ms | 78 / 60 ms | 8340 | 1,21 GB | 6 min 40 s | ✅ 4 de 4 |
| Pico (sábado) | 150 | 2076 | 3901 (24,4) | 0 % | 20 / 6 ms | 90 / 75 ms | 6267 | 1,55 GB | 2 min 40 s | ✅ 4 de 4 |
| Estrés | 200 | 8244 | 13 603 (26,2) | 0 % | 52 / 21 ms | 80 / 59 ms | 26 928 | 4,47 GB | 8 min 38 s | ✅ 4 de 4 |

En las cuatro, el 100 % de las comprobaciones fueron correctas.

```mermaid
xychart-beta
  title "p95 (ms) según alumnos a la vez"
  x-axis ["2 (humo)", "50 (carga)", "150 (pico)", "200 (estrés)"]
  y-axis "milisegundos" 0 --> 300
  bar [260, 23, 20, 52]
  line [178, 78, 90, 80]
```

*Barras: Hosting. Línea: función `estadoExamenSemanal`.*

## 13.5 Análisis

1. **No se encontró el límite.** Con 200 alumnos a la vez (26 pedidos por
   segundo) no falló ni un pedido, y el p95 quedó muy por debajo de los
   umbrales: 52 ms en Hosting (umbral de 1500 ms) y 80 ms en la función
   (umbral de 3000 ms). Sinchi aguanta al menos **200 postulantes
   simultáneos**; el límite está más arriba.
2. **El pico del sábado no se notó.** Pasar de 10 a 150 alumnos en 30
   segundos no subió los tiempos (p95 de la función: 90 ms). Es el efecto de
   la arquitectura serverless (cap. 8): Cloud Functions crea instancias
   nuevas sola, y cada instancia atiende varios pedidos a la vez, así que el
   tope de `maxInstances: 10` no se alcanzó.
3. **Hosting fue más rápido con más gente.** El humo (260 ms de p95) tuvo
   arranques «en frío» de la CDN; con carga sostenida los archivos ya
   estaban en los nodos cercanos y bajó a 20-50 ms.
4. **La caché del navegador hizo la mayor parte del trabajo.** En estrés se
   evitaron 26 928 descargas porque el «celular» ya tenía el archivo
   fresco. Lo que más pesa son las primeras visitas: con solo un 10 % de
   celulares nuevos se recibieron 4,47 GB, casi todo `main.dart.js` (la app
   compilada).
5. **No hubo revalidaciones (304)** porque Firebase Hosting entrega por
   defecto `max-age=3600` (1 hora) y ninguna prueba duró tanto: todo lo
   guardado seguía fresco. Al repetir «carga» con la caché configurada se
   descubrió que Firebase Hosting no responde 304 con `no-cache`: la
   comparación de las tres mediciones está en el cap. 11.

**Qué se haría si crece:** subir `maxInstances` antes de abrir al público,
`minInstances: 1` los sábados para evitar arranques en frío, y mantener la
caché del cap. 11 (lo pesado 1 hora en la CDN, lo liviano siempre
revalidado).

## 13.6 Límites de la prueba

- Una sola cuenta de prueba para todos los usuarios virtuales: Firestore lee
  siempre los mismos documentos (en la realidad serían distintos).
- No se prueban la IA (Gemini) ni los pagos (Culqi): tienen cuotas y costo
  propios.
- No se escribe nada: el envío del examen bajo carga queda fuera (spec 016,
  §5).
- La cuenta de prueba empieza su plan el lunes 7 de diciembre, así que la
  función respondió «semana 0»: valida el token y lee usuario y matrícula
  (2 lecturas) pero no llega a leer el examen. Repetir «pico» desde el
  sábado 12, con su examen abierto, mide el camino completo (6 lecturas).
- Las pruebas salen de servidores de GitHub en EE. UU., cerca de
  `us-central1`; desde Ayacucho cada pedido suma la latencia de la red
  (se puede medir con `humo` desde la PC, ver `k6/README.md`).
