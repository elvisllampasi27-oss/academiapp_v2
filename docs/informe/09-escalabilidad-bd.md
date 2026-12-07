# 9. Escalabilidad de la base de datos

La base de datos es **Cloud Firestore** (documentos, sin servidor). Firestore
se reparte sola entre servidores a medida que crecen los datos. Lo que sí
depende del equipo es **cómo se guardan y se consultan los datos**: una mala
forma de leer cuesta lo mismo con 10 alumnos que con 10 000, multiplicado.
Este capítulo muestra las decisiones de modelo que mantienen bajos el costo
y el tiempo de cada pantalla. El modelo completo está en el cap. 2
(§2.3) y en `docs/ARQUITECTURA.md`.

## 9.1 Por qué Firestore

| Necesidad de Sinchi | Cómo la cubre Firestore |
|---|---|
| Picos los sábados (examen semanal) | Escala automática; no hay que dimensionar un servidor |
| La app lee directo, sin backend en medio | **Reglas de seguridad** (`firestore.rules`, 746 líneas, más de 50 colecciones) deciden qué puede leer y escribir cada usuario |
| Muchas lecturas, pocas escrituras | Se paga por documento leído: el modelo se diseña para leer pocos documentos |
| Celulares con mala señal | En Android, el SDK guarda en el celular lo último leído y lo muestra si se corta la conexión |

## 9.2 Cinco reglas de modelado

### 1. Documentos resumen: leer lo que se usa junto, de una vez

El temario de un ciclo (17 cursos, 205 temas) vive en **dos documentos**:
`curriculos/{versión}` (estructura) y `publicaciones_version/{versión}`
(qué temas ya están publicados).

```mermaid
xychart-beta
  title "Lecturas de Firestore al abrir el Inicio"
  x-axis ["Antes (un documento por tema)", "Ahora (documentos resumen)"]
  y-axis "lecturas" 0 --> 240
  bar [220, 2]
```

`lib/features/academic/infrastructure/repositories/repositorio_curriculo_firestore.dart`
lo documenta: *«antes eran ~220 lecturas por apertura del inicio»*. Inicio y
Cursos comparten esas 2 lecturas. El documento pesa unos 40 KB, lejos del
límite de 1 MiB por documento de Firestore.

### 2. Ids con significado: leer en vez de buscar

| Documento | Id | Qué evita |
|---|---|---|
| Progreso de una clase | `progreso_clases/{uid}__{versión}__{tema}` | Una consulta con filtros: es una lectura directa |
| Examen semanal rendido | `simulacros/{uid}__{examen}` | Dar el examen dos veces: el id ya existe |
| Intento de quiz | `intentos_evaluacion/{uid}__{intentoId}` | Duplicados si el celular reenvía |
| Respuesta | `respuestas/{intento}__{pregunta}` | Igual |
| Pago | `pagos/culqi__{cargo}`, `pagos/beca__{uid}__{cupón}` | Activar Premium dos veces con el mismo cobro |
| Dudas del tutor | `uso_tutor/{uid}__{día}` | Contar las dudas del día sin consultar todas |
| Marca en un aporte | `aportes_marcas/{uid}_{aporte}` | Un «me gusta» repetido |

Esto hace a las escrituras **idempotentes**: si la red falla y el pedido se
repite, el resultado es el mismo.

### 3. Lo secreto, en otra colección

`preguntas` (las lee el alumno) y `claves_preguntas` (solo el servidor),
con el mismo id. Igual para `preguntas_semanales` / `claves_semanales` y
`preguntas_examen` / `claves_examen`. La corrección la hace una función
(cap. 8) y el alumno nunca descarga las respuestas.

### 4. Lo que se cuenta, se guarda contado

Contar documentos cuesta una lectura por documento. Por eso los contadores
se mantienen al escribir, dentro de una **transacción**:

| Contador | Dónde | Se actualiza |
|---|---|---|
| Me gusta / guardados de un aporte | campo del aporte | ±1 en la misma transacción que la marca |
| Corazones de una clase de docente | campo de la clase | `FieldValue.increment(1)` |
| Usos de un cupón | `cupones/{código}.usos` | `increment(1)` al aprobar el pago |
| Subidas del día (tope global) | `aportes_global/{día}` | En la transacción de la subida |
| Número de hoja de reclamación | `contadores/reclamos_{año}` | Transacción: número correlativo sin repetir |

El código usa transacciones o lotes en 49 lugares.

### 5. Consultas siempre acotadas

Cada consulta va filtrada por el usuario (`where('usuarioId', '==', uid)`)
o con `limit`: el scroll de Aportes trae lotes ordenados por
`aprobadoEn`, el registro del panel las últimas 8 acciones, la limpieza de
subidas un lote por hora.

## 9.3 Índices

Firestore crea solo los índices de un campo. Los compuestos (consultas con
varios filtros y un orden) se declaran en `firestore.indexes.json` y el CD
los despliega junto con las reglas (`--only hosting,firestore:rules,firestore:indexes,storage`):

| Colección | Campos | Consulta que lo usa |
|---|---|---|
| `aportes` | `estado`, `aprobadoEn` ↓ | Scroll de Aportes |
| `aportes` | `estado`, `curso`, `aprobadoEn` ↓ | Scroll filtrado por curso |
| `aportes` | `estado`, `curso`, `tema`, `aprobadoEn` ↓ | Scroll filtrado por tema |
| `aportes` | `docenteUid`, `creadoEn` ↓ | «Mis aportes» del docente |
| `en_vivos` | `estado`, `fin` | En vivos activos |

Son solo 5 porque el modelo evita consultas complejas: casi todo se lee por
id (§9.2.2) o desde un documento resumen (§9.2.1).

## 9.4 Cómo crece con más alumnos

| Dato | Crece con | Por alumno | Nota |
|---|---|---|---|
| Temario | Número de ciclos | 0 (compartido) | 2 documentos por ciclo |
| Perfil y matrícula | Alumnos | 2 documentos | — |
| Progreso, intentos, respuestas, evidencias | Alumnos × actividad | Crece con el uso | Cada alumno solo lee lo suyo |
| Exámenes semanales | Alumnos × semanas | 1 por semana | Id `uid__examen` |
| Uso del tutor | Alumnos × días | 1 por día con dudas | — |

Lo que lee cada alumno **no crece** con el total de alumnos: sus pantallas
leen sus documentos y los documentos compartidos del temario. Por eso Firestore
puede repartir la carga entre servidores sin cuellos de botella.

## 9.5 Límites conocidos y siguiente paso

| Punto | Hoy | Al crecer |
|---|---|---|
| **Ranking semanal** (`rankingSemanal`) | Lee todos los exámenes rendidos de esa semana y ordena en la función; con cientos de alumnos son cientos de lecturas por consulta | Calcular el ranking una vez al cerrar el examen y guardarlo en `rankings/{examen}` (1 lectura por alumno) |
| **Lista de estudiantes del panel** | Lee todos los usuarios y matrículas: ~2 lecturas por estudiante, aceptable con cientos (lo dice el comentario del repositorio) | Paginación con `startAfter` y búsqueda por prefijo |
| **Documentos muy escritos** | Un contador de «me gusta» en un aporte muy popular | Firestore admite del orden de 1 escritura sostenida por segundo por documento: usar **contadores distribuidos** (varios documentos que se suman) si un aporte se vuelve viral |
| **Copias de seguridad** | El contenido académico (temario, preguntas, exámenes) se vuelve a cargar con los scripts de `tool/` (cap. 14); los datos de alumnos no tienen copia programada | Exportaciones programadas de Firestore a Storage |

## 9.6 Evidencia

| Qué | Dónde |
|---|---|
| Reglas de seguridad | `firestore.rules`, pruebas en `reglas/reglas.test.js` (34, en el emulador) |
| Índices compuestos | `firestore.indexes.json` |
| Documentos resumen del temario | `repositorio_curriculo_firestore.dart` |
| Ids con significado y transacciones | `functions/src/assessment/enviar_intento_evaluacion.js`, `functions/src/premium/cobro_culqi.js`, `functions/src/aportes/interaccion.js` |
| Carga sobre las lecturas | k6 llama a `estadoExamenSemanal`, que lee Firestore: p95 ≤ 90 ms con 200 alumnos (cap. 13) |
| Modelo de datos | cap. 2 §2.3, `docs/ARQUITECTURA.md` |
