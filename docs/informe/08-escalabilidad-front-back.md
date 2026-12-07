# 8. Escalabilidad del frontend y del backend

Sinchi no tiene servidores propios que mantener encendidos. El frontend es
un sitio estático en una CDN y el backend son funciones *serverless* que la
nube multiplica según la demanda. Este capítulo explica cómo crece cada parte
y qué se midió (cap. 13).

## 8.1 Vista general

```mermaid
flowchart LR
  subgraph Alumnos
    A1[Celular Android]
    A2[Navegador]
  end
  subgraph Frontend["Frontend · estático"]
    CDN[Firebase Hosting<br/>CDN global, nodo Lima]
  end
  subgraph Backend["Backend · serverless (us-central1)"]
    F[Cloud Functions 2.ª gen.<br/>24 funciones<br/>0 → 10 instancias × 80 pedidos]
    G[Gemini<br/>tutor y preguntas]
    C[Culqi<br/>pagos]
  end
  subgraph Datos
    FS[(Firestore)]
    ST[(Storage<br/>videos, PDF, fotos)]
  end
  A2 -->|HTML, JS, imágenes| CDN
  A1 & A2 -->|lecturas permitidas por las reglas| FS
  A1 & A2 -->|callable: corregir, examen, tutor, pago| F
  F --> FS & ST & G & C
```

Hay tres caminos y cada uno escala por separado:

| Camino | Qué viaja | Quién lo atiende | Cómo escala |
|---|---|---|---|
| Archivos de la app | `main.dart.js`, imágenes, separatas | CDN de Firebase Hosting | Copias en nodos de todo el mundo; el origen casi no trabaja (cap. 11) |
| Lecturas simples | Temario, perfil, avisos | Firestore directo desde la app | Firestore escala solo; las **reglas** deciden qué puede leer cada alumno |
| Operaciones con reglas de negocio | Corregir, examen semanal, ranking, tutor, pago | Cloud Functions | Instancias nuevas según la demanda |

## 8.2 Frontend

| Decisión | Efecto en la escala |
|---|---|
| **Flutter web compilado a archivos estáticos** | No hay servidor que renderice páginas: servir a 10 o a 10 000 alumnos es copiar los mismos archivos |
| **CDN de Firebase Hosting** | Cada alumno descarga del nodo más cercano (Lima para Perú, cap. 10) |
| **Caché por tipo de archivo** (cap. 11) | Imágenes 7 días, `main.dart.js` 1 hora, HTML siempre revalidado. En la prueba de estrés se evitaron 26 928 descargas porque el navegador ya tenía el archivo |
| **Temario en 2 documentos resumen** | El Inicio pasa de ~220 lecturas a 2, y Cursos reutiliza las mismas (cap. 9) |
| **Estado en memoria por sesión** | `RepositorioCurriculoFirestore` guarda el temario leído; cambiar de pestaña no vuelve a leer |
| **App Android y web con el mismo código** | Una sola base para mantener; las dos usan el mismo backend |
| **Lanzamiento gradual** | Aportes se enciende para el 10 %, 50 % o 100 % de alumnos desde el panel (cap. 7) |

## 8.3 Backend

`functions/index.js`:

```js
// Límite de instancias: protege el presupuesto ante abuso o bucles.
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });
```

| Parámetro | Valor | Significado |
|---|---|---|
| Generación | 2.ª (Cloud Run) | Cada instancia atiende varios pedidos a la vez |
| CPU por instancia | 1 (valor por defecto de la 2.ª gen. con ≤ 2 GB) | Permite concurrencia |
| Concurrencia | 80 pedidos por instancia (por defecto con CPU ≥ 1) | Una instancia aguanta muchos alumnos |
| Instancias | 0 → 10 (`maxInstances`) | Sin tráfico no cuesta; con tráfico crece sola hasta 10 |
| Capacidad teórica | 10 × 80 = **800 pedidos simultáneos** | Muy por encima de lo medido |
| Excepciones | `registrarReclamo` máx. 2; `prepararDescargaAporte` 512 MiB; tutor 90 s; eliminar cuenta 300 s | Cada función con lo que necesita |

**Otras decisiones que ayudan a escalar:**

- **Funciones sin estado.** Ninguna guarda datos del alumno entre pedidos;
  cualquier instancia puede atender a cualquiera. La única memoria es la
  configuración del panel por 60 s (`functions/src/comun/plan.js`, cap. 11),
  que ahorra una lectura por pedido.
- **Una función por módulo** (`src/assessment`, `src/examenes`,
  `src/tutor`…): cada una se despliega y escala por separado. El CD solo
  redespliega funciones si cambió `functions/` (cap. 12).
- **Límites por alumno** que protegen el costo: dudas diarias del tutor
  (`uso_tutor/{uid}__{día}`), un intento por examen semanal, tope diario de
  vistas en Aportes.
- **Trabajo pesado en segundo plano.** La marca de agua de los videos se
  hace en un disparador de Firestore (`prepararDescargaAporte`), y la
  limpieza de subidas abandonadas en una tarea programada cada hora. El
  alumno no espera esos procesos.

## 8.4 Lo que se midió

Resultados de k6 contra producción (cap. 13):

| Escenario | Alumnos a la vez | Pedidos/s | Fallos | Hosting p95 | Función p95 |
|---|---:|---:|---:|---:|---:|
| Carga | 50 | 9,8 | 0 % | 23 ms | 78 ms |
| Pico del sábado | 10 → 150 en 30 s | 24,4 | 0 % | 20 ms | 90 ms |
| Estrés | 200 | 26,2 | 0 % | 52 ms | 80 ms |

```mermaid
xychart-beta
  title "Función estadoExamenSemanal: p95 (ms) vs. alumnos"
  x-axis ["50", "150 (pico)", "200"]
  y-axis "ms" 0 --> 3000
  bar [78, 90, 80]
  line [3000, 3000, 3000]
```

*Barras: p95 medido. Línea: umbral aceptado (3000 ms).*

El tiempo de respuesta **no creció** al pasar de 50 a 200 alumnos: la
latencia se mantuvo plana, que es lo que se espera de un sistema que escala
horizontalmente. El límite no se alcanzó.

## 8.5 Límites conocidos y siguiente paso

| Límite | Por qué hoy no es problema | Qué hacer al crecer |
|---|---|---|
| `maxInstances: 10` | 800 pedidos simultáneos de capacidad; se midió hasta 26 pedidos/s | Subirlo antes de abrir a todo el público; vigilar el costo |
| Arranque en frío (primera llamada tras inactividad) | Solo en el primer pedido; el humo mostró p95 de 178 ms | `minInstances: 1` para las funciones del examen, solo los sábados |
| Región `us-central1` (EE. UU.) | La función tarda 60–90 ms (p95 y promedio medidos); aceptable | Evaluar una región más cercana (São Paulo) solo si la base de datos también se mueve; separarlas sumaría latencia |
| Gemini (tutor) | Cuota diaria de dudas por alumno; si Gemini falla, la duda no se descuenta | Ampliar la cuota de la API y guardar respuestas a dudas frecuentes |
| `main.dart.js` pesa varios MB | Se descarga una vez por hora como máximo (cap. 11) | Separar la app en partes con *deferred loading* |

## 8.6 Evidencia

| Qué | Dónde |
|---|---|
| Opciones globales de las funciones | `functions/index.js` |
| Opciones por función | `functions/src/**` (`timeoutSeconds`, `memory`, `maxInstances`) |
| Caché del frontend | `firebase.json`, cap. 11 |
| Pruebas de carga | `k6/`, workflow **Carga (k6)**, cap. 13 |
| Despliegue independiente de Hosting y funciones | `.github/workflows/cd.yml`, cap. 12 |
