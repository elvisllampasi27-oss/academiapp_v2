# Plan técnico: Pruebas de punta a punta (E2E)

- **Especificación:** [`spec.md`](spec.md)
- **Fecha:** 2026-12-06

## 1. Resumen técnico

Una prueba de `integration_test` arranca `AcademiApp` (la misma raíz que usa
`lib/main.dart`) con un `Dependencias` armado solo con datos falsos en
memoria. Desde ahí se toca la pantalla como lo haría un alumno: bienvenida,
registro, plan, cursos, tema, quiz, exámenes, ranking y Premium. En el CI
corre en Chrome sin ventana con `flutter drive` y guarda capturas como
evidencia; en la PC se puede correr en el celular.

## 2. Contexto técnico

| Tema | Decisión |
|---|---|
| Herramienta | `integration_test` + `flutter_driver` (SDK de Flutter, sin paquetes externos) |
| Punto de entrada | `AcademiApp(dependencias: …)`: sin `Firebase.initializeApp` |
| Datos | `integration_test/apoyo/sinchi_falso.dart`: un `Dependencias` con las 27 piezas falsas. Los dobles viven **dentro** de `integration_test/`: al compilar para la web, Flutter solo ve esa carpeta y `lib/` (no puede importar `test/`) |
| Fecha | Real (`DateTime.now()`); los datos se arman respecto a hoy |
| Esperas | Sin `pumpAndSettle`: la app tiene animaciones que no terminan (fondo de puntos, esfera del tutor). Se espera cuadro a cuadro hasta que aparece lo buscado, con límite de tiempo |
| CI | Workflow aparte `.github/workflows/e2e.yml` (no toca `ci.yml` ni `cd.yml`): Chrome + chromedriver, `flutter drive -d web-server` |
| Capturas | `--dart-define=CAPTURAS=true`; el driver las guarda en `build/capturas_e2e/` y el CI las sube como artefacto |
| Servidor | Ninguno: nada sale a Firebase |

## 3. Revisión contra la constitución

| Artículo | ¿Cumple? | Nota |
|---|---|---|
| I. La especificación manda | ✅ | La spec se aclaró (§6) antes de escribir código |
| II. Dominio sin Firebase | ✅ | Gracias a II se puede: todo entra por interfaces y se reemplaza en `Dependencias` |
| III. El servidor decide plata y notas | ✅ | La corrección y el examen los «decide» un servidor falso, como en producción decide Functions |
| IV. Reglas niegan lo no declarado | — | No hay colecciones nuevas |
| V. Pruebas y CI verde | ✅ | Agrega el nivel E2E que faltaba; corre en cada PR |
| VI. Fallar cerrado | — | No aplica |
| VII. Rastro del panel | — | No aplica |
| VIII. Pensado para el postulante | ✅ | Se prueba en Chrome con tamaño de celular (430×932) |
| IX. Simple antes que ingenioso | ✅ | Sin Patrol ni Appium: solo el SDK de Flutter |
| X. Costos bajo control | ✅ | Cero lecturas a Firebase |

## 4. Diseño

### Archivos

| Capa | Archivo | Cambio |
|---|---|---|
| Datos falsos | `integration_test/apoyo/sinchi_falso.dart` | nuevo: `SinchiFalso` arma el `Dependencias` y deja ver lo que «recibió el servidor» |
| Ayudas | `integration_test/apoyo/acciones.dart` | nuevo: `esperar`, `tocar`, `escribir`, `irAPestana`, `volverAlInicio`, `capturar` |
| Flujos | `integration_test/flujos_alumno_test.dart` | nuevo: E2E-1 a E2E-4 |
| Driver | `test_driver/integration_test.dart` | nuevo: guarda las capturas |
| Dependencias | `pubspec.yaml` | `integration_test` y `flutter_driver` en `dev_dependencies` |
| CI | `.github/workflows/e2e.yml` | nuevo |
| Documentación | `docs/informe/06-pruebas-e2e.md` | nuevo: cómo correrlas y qué prueba cada una |

### Escenarios de datos

| Escenario | Sesión | Matrícula | Premium |
|---|---|---|---|
| `nuevo` (E2E-1) | sin sesión | ninguna; la crea `prepararCuenta` falso al registrarse | prueba gratis de 7 días |
| `conPlan` (E2E-2, E2E-3) | Ana con sesión | activa, empezó el lunes de esta semana | prueba vigente |
| `enPausa` (E2E-4) | Ana con sesión | activa, empezó hace 3 semanas | la prueba terminó hace 7 días |

Temario falso: 2 áreas, 3 cursos (Aritmética, Álgebra, Lenguaje), 6 temas,
todos publicados. El tema «Polinomios» tiene un contenido, un recurso de
ejercicios (sin video) y un quiz de 2 preguntas (la correcta es siempre «b»).

### Secuencia (E2E-2)

```mermaid
sequenceDiagram
  participant T as Prueba E2E
  participant App as AcademiApp
  participant S as Servidor falso
  participant E as Evidencias falsas
  T->>App: Cursos → Álgebra → Polinomios
  T->>App: Empezar quiz, responde a y b, Enviar
  App->>S: enviar(intentoId, respuestas)
  S->>E: guarda 2 evidencias (1 bien, 1 mal)
  S-->>App: 1 de 2 correctas
  T->>App: vuelve al Inicio
  App->>E: lee evidencias → BKT → ruta
  App-->>T: ya no dice «Resuelve las prácticas…»
```

## 5. Estrategia de pruebas

| Nivel | Qué se prueba | Dónde |
|---|---|---|
| E2E web | E2E-1 a E2E-4 | CI (`e2e.yml`), Chrome sin ventana |
| E2E Android | Los mismos flujos | PC de Elvis con el celular: `flutter test integration_test -d <id>` |
| Análisis | El código de `integration_test/` y `test_driver/` | `flutter analyze` del CI actual |

## 6. Despliegue

No se despliega nada. El workflow nuevo solo corre pruebas y sube capturas.
