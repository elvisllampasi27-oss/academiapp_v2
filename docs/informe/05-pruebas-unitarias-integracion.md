# 5. Pruebas unitarias y de integración

Cada spec (`specs/001`–`017`) tiene una sección de **trazabilidad** que
une sus criterios de aceptación con las pruebas que los comprueban. Este
capítulo resume cuántas pruebas hay, qué tipo de prueba es cada una y cuánto
del código ejecutan.

## 5.1 Pirámide de pruebas

```mermaid
flowchart TB
  E2E["E2E · 4 flujos<br/>app entera en Chrome (cap. 6)"]
  INT["Integración · reglas de Firestore en el emulador,<br/>pantallas con sus servicios, funciones con sus dependencias"]
  UNI["Unitarias · dominio (BKT, calendario, ruta, validaciones),<br/>scripts y utilidades"]
  E2E --- INT --- UNI
  style E2E fill:#f4a261,color:#000
  style INT fill:#e9c46a,color:#000
  style UNI fill:#2a9d8f,color:#fff
```

Muchas pruebas rápidas abajo (milisegundos, sin red), menos pruebas arriba
(más lentas, prueban la unión de las piezas).

## 5.2 Inventario

| Suite | Dónde | Herramienta | Archivos | Pruebas | Tipo |
|---|---|---|---:|---:|---|
| App y panel (Flutter) | `test/` | `flutter test` | 100 | 423 | Unitarias (dominio) e integración de widgets (pantalla + servicio + repositorio falso) |
| Cloud Functions | `functions/test/` | `node --test` | 20 | 130 | Unitarias e integración de cada función con Firestore/Gemini/Culqi simulados |
| Reglas de Firestore | `reglas/reglas.test.js` | emulador de Firestore + `@firebase/rules-unit-testing` | 1 | 34 | **Integración real**: las reglas corren en el emulador oficial |
| Scripts del administrador y del CD | `tool/test/` | `node --test` | 10 | 59 | Unitarias |
| Escenarios de k6 | `k6/test/` | `node --test` | — | 13 | Unitarias de la lógica de los escenarios (caché del navegador, resumen) |
| **Total** | | | | **659** | más 4 flujos E2E (cap. 6) |

Todas corren en cada push y pull request (`.github/workflows/ci.yml`, jobs
`app`, `node` y `reglas`); el CD solo despliega si el CI terminó en verde
(cap. 12).

## 5.3 Ejemplos por tipo

**Unitaria de dominio** — sin Flutter ni Firebase, solo lógica:

| Prueba | Qué comprueba | Spec |
|---|---|---|
| `student_model/domain/services/modelo_bkt_service_test.dart` | El BKT aumenta la estimación de conocimiento con una respuesta correcta y aplica la probabilidad de aprendizaje | 005 |
| `adaptive_engine/domain/services/adaptive_engine_service_test.dart` | Recomienda reforzar, practicar o profundizar según el dominio y ordena «Mi ruta» por prioridad | 005 |
| `academic/domain/services/calendario_academico_service_test.dart` | Distribuye los temas de lunes a sábado; si el ciclo empieza viernes, salta el domingo | 003 |
| `identity/domain/values/validacion_credenciales_test.dart` | Formato de correo, largo mínimo de contraseña, nombre de 1 a 80 letras | 001 |

**Integración de widgets** — la pantalla real con sus servicios reales y
repositorios en memoria:

| Prueba | Qué comprueba |
|---|---|
| `assessment/presentation/practica_page_test.dart` | El quiz muestra la corrección del servidor; si el servidor falla, no se pierden las respuestas |
| `identity/presentation/pantallas_autenticacion_test.dart` | Mensaje amigable con credenciales inválidas, contraseñas que no coinciden, recuperar contraseña |
| `admin/pagos_admin_test.dart` | Un pago solo se aprueba después de verificarlo |

**Integración con el emulador** — `reglas/reglas.test.js` arranca el
emulador de Firestore y prueba las reglas reales de `firestore.rules`:
«el estudiante crea su perfil como estudiante activo y nada más», «cambia su
nombre, pero no su plan, rol ni estado», «nadie lee el perfil de otro, salvo
el administrador», «el estudiante nunca lee las claves de las preguntas».

**Funciones** — `functions/test/calificar.test.js` califica en el servidor
(el cliente no conoce las claves); `cobro_culqi.test.js` y
`compra_play.test.js` activan Premium solo con un cobro válido;
`plan.test.js` comprueba la caché de configuración de 60 s (cap. 11).

## 5.4 Cobertura

Se mide con `flutter test --coverage` (archivo `coverage/lcov.info`) y se
resume con `tool/cobertura.js`. El CI lo hace en cada push: escribe la tabla
en el resumen del job, sube `lcov.info` como artefacto **cobertura-lcov** y
**falla si la cobertura total baja de 75 %**.

**Total: 77,4 %** — 11 533 de 14 894 líneas de `lib/` (223 archivos).

| Capa (cap. 3) | Líneas | Cubiertas | % |
|---|---:|---:|---:|
| Dominio | 1 161 | 1 117 | **96,2 %** |
| Presentación (app del alumno) | 6 927 | 5 913 | 85,4 % |
| Panel de control | 6 057 | 4 185 | 69,1 % |
| Infraestructura (Firestore, Functions) | 711 | 295 | 41,5 % |
| Núcleo y otros | 38 | 23 | 60,5 % |

```mermaid
xychart-beta
  title "Cobertura por capa (%)"
  x-axis ["Dominio", "Presentación", "Panel", "Infraestructura"]
  y-axis "%" 0 --> 100
  bar [96.2, 85.4, 69.1, 41.5]
```

Por módulo (los más grandes):

| Módulo | % | | Módulo | % |
|---|---:|---|---|---:|
| student_model (BKT) | 98 % | | assessment (quiz) | 86 % |
| recordatorios | 97 % | | tutor | 86 % |
| app (shell, Inicio) | 93 % | | exams | 83 % |
| core | 91 % | | narrations | 82 % |
| adaptive_engine (ruta) | 91 % | | aportes | 76 % |
| identity | 90 % | | seminars | 73 % |
| academic | 90 % | | teachers | 70 % |
| premium | 88 % | | admin (panel) | 69 % |
| enrollment | 87 % | | reportes | 48 % |

### Lectura de los números

- **El dominio está casi completo (96 %).** Es donde están las reglas que
  importan (BKT, ruta adaptativa, calendario, validaciones), y por la
  arquitectura limpia se prueba sin Flutter ni Firebase.
- **La infraestructura es baja a propósito (41 %).** Son los adaptadores a
  Firestore y Functions: traducir documentos a entidades. Lo que importa de
  esa capa se prueba de otra forma: las **reglas** en el emulador (§5.3), las
  **funciones** con su propia suite (130 pruebas) y el flujo completo en los
  **E2E** y en **k6** contra producción (cap. 13). `firebase_options.dart`
  (0 %) es generado por FlutterFire.
- **Siguiente paso:** subir `reportes` (48 %) y el panel (69 %), que son
  pantallas de administración con menos lógica propia.

## 5.5 Cómo reproducirlo

```powershell
flutter test --coverage
node tool/cobertura.js coverage/lcov.info
cd functions; npm test; cd ..
cd tool; npm test; cd ..
cd reglas; npm test; cd ..      # necesita Java 11+ (emulador)
```

## 5.6 Evidencia

| Qué | Dónde |
|---|---|
| Pruebas de la app y el panel | `test/` (100 archivos) |
| Pruebas de las funciones | `functions/test/` |
| Pruebas de reglas en el emulador | `reglas/reglas.test.js` |
| Cobertura en cada push | job `app` de **CI**: resumen del job y artefacto `cobertura-lcov` |
| Script de cobertura y sus pruebas | `tool/cobertura.js`, `tool/test/cobertura.test.js` |
| Trazabilidad criterio → prueba | sección «Trazabilidad» de cada `specs/NNN/spec.md` |
