# Desarrollo guiado por especificaciones (SDD) en Sinchi

## Qué es y cómo lo usamos

En SDD (*Spec-Driven Development*) la especificación es el artefacto
principal: primero se escribe **qué** debe hacer el sistema y cómo se
comprueba, y recién después el código. El código "obedece" a la
especificación, y las pruebas son la prueba de que obedece.

Sinchi usa la estructura de **GitHub Spec Kit**:

```
.specify/
  memory/constitution.md      reglas que toda funcionalidad cumple
  templates/                  plantillas de spec, plan y tareas
specs/
  README.md                   índice y estado de cada especificación
  NNN-nombre/
    spec.md                   QUÉ y POR QUÉ (historias, requisitos, criterios)
    plan.md                   CÓMO (capas, datos, reglas, pruebas)
    tasks.md                  PASOS (pruebas primero, luego código)
```

El flujo de cada funcionalidad:

```mermaid
flowchart LR
  P[Pedido] --> S[spec.md<br/>qué y por qué]
  S --> C{¿Dudas?}
  C -- sí --> S
  C -- no --> PL[plan.md<br/>cómo + constitución]
  PL --> T[tasks.md]
  T --> PR[Pruebas que fallan]
  PR --> COD[Código hasta que pasen]
  COD --> CI[CI verde en el PR]
  CI --> CD[Merge → CD despliega]
  CD --> V[Se ve en la app y el panel]
  V -. trazabilidad .-> S
```

## Dos etapas en este proyecto (dicho con honestidad)

1. **Especificaciones retroactivas (001 a 012).** El MVP se construyó
   primero. Para ordenarlo, se reconstruyeron sus especificaciones a partir
   del producto que funciona: cada criterio de aceptación apunta a la prueba
   automática que ya lo comprueba. Están marcadas como «retroactiva». Sirven
   como documentación viva y como base para cambiar el sistema sin romperlo.
2. **SDD de verdad (013 en adelante).** Desde aquí, toda funcionalidad nueva
   (CD, caché, pruebas E2E, pruebas de carga y lo que se pida en clase)
   empieza con `spec.md`, pasa por `plan.md` y `tasks.md`, y solo después se
   programa.

## Cómo se pide una funcionalidad nueva (paso a paso)

| Paso | Qué hago | Dónde | Tiempo aprox. |
|---|---|---|---|
| 1 | Copio la plantilla a `specs/NNN-nombre/spec.md` y escribo el pedido con las palabras de quien lo pidió | `.specify/templates/spec-template.md` | 1 min |
| 2 | Escribo historias de usuario y criterios **Dado / Cuando / Entonces** | `spec.md` | 5 min |
| 3 | Marco las dudas como `[NECESITA ACLARACIÓN]` y las resuelvo con quien pidió | `spec.md` | 2 min |
| 4 | Hago el plan: qué capa, qué colección, qué regla; lo reviso contra la constitución | `plan.md` | 5 min |
| 5 | Parto el plan en tareas, con las pruebas primero | `tasks.md` | 2 min |
| 6 | Escribo la prueba del criterio CA-1.1 y la veo **fallar** | `test/...` | 3 min |
| 7 | Escribo el código mínimo hasta que pase | `lib/...` | 5-15 min |
| 8 | Lo veo funcionar **en vivo** con recarga en caliente | navegador | segundos |
| 9 | Lleno la trazabilidad, abro el PR, el CI lo revisa y el CD lo publica | GitHub | 5-10 min |

Con un asistente de IA (Claude Code o GitHub Copilot con Spec Kit) los pasos
2, 4 y 5 se generan a partir del pedido con `/speckit.specify`,
`/speckit.plan` y `/speckit.tasks`, y **se revisan a mano**: la IA propone,
el desarrollador decide. La constitución hace que el plan respete la
arquitectura.

## Cómo llega un cambio a la app y al panel

Hay tres velocidades, y conviene saber cuál mostrar:

| Velocidad | Qué cambia | Cómo se ve |
|---|---|---|
| **Segundos** (desarrollo) | Código Dart | `flutter run -d chrome` y tecla `r` (recarga en caliente): la pantalla cambia sin perder el estado |
| **Al momento** (datos) | Contenido o configuración desde el panel | El panel escribe en Firestore; la app lo lee al abrir la pantalla. Lo que el panel escucha con `snapshots()` (bandeja, pagos, aportes, docentes) se actualiza solo. Las funciones leen `config/funciones` con caché de 60 s |
| **Minutos** (producción) | Código fusionado a `main` | GitHub Actions corre las pruebas y despliega en Firebase Hosting y Functions |

```mermaid
flowchart LR
  subgraph Dev[PC del desarrollador]
    E[Editor] -->|r| HR[App en Chrome<br/>recarga en caliente]
  end
  E -->|git push| GH[GitHub PR]
  GH -->|CI: format, analyze, test| OK{¿verde?}
  OK -- sí, merge --> CD[CD: build web + firebase deploy]
  CD --> H[Hosting /app y /admin]
  CD --> F[Cloud Functions]
  P[Panel /admin] -->|escribe| FS[(Firestore)]
  FS -->|lee| A[App /app y Android]
  F <--> FS
  H --> A
```

## Guion para la pregunta «agrega una funcionalidad nueva aquí mismo»

Si el docente pide, por ejemplo, *«que el alumno vea una meta diaria de
preguntas en el Inicio y que el administrador fije la meta por defecto»*:

1. **Abrir dos ventanas:** la app (`flutter run -d chrome`) y el panel
   (`flutter run -d chrome -t lib/main_admin.dart`). Mejor contra el
   proyecto de prácticas o con datos de prueba, nunca con alumnos reales.
2. **Escribir la especificación delante de él** (`specs/0NN-meta-diaria/spec.md`):
   - HU-1 (alumno): *Dado* que la meta es 10 y hoy respondió 4, *cuando*
     abre Inicio, *entonces* ve «4 de 10».
   - HU-2 (admin): *Dado* el panel en Configuración, *cuando* cambia la meta
     a 15 y guarda, *entonces* un alumno sin meta propia ve «de 15».
3. **Plan en una tabla:** campo `metaDiaria` en `config/academia`
   (ya lo leen la app y Functions); cálculo en el dominio
   (`student_model`, que ya cuenta preguntas por día en `actividad_alumno`);
   tarjeta en `lib/app/inicio/`; campo en `lib/admin/configuracion/`.
   Revisar la constitución: dominio puro ✅, rastro en `registro_admin` ✅,
   regla de `config` ya solo deja escribir al admin ✅.
4. **Prueba primero:** una prueba unitaria del cálculo («4 de 10», «meta
   cumplida»). Correrla y que falle.
5. **Código mínimo**, `r` en la terminal: la tarjeta aparece en el Inicio.
6. **En el panel**, cambiar la meta y guardar; volver a abrir el Inicio en la
   app: muestra la meta nueva. Ahí se ve el viaje panel → Firestore → app.
7. **Cerrar:** `flutter test`, trazabilidad en la spec, PR. Explicar que al
   fusionar el CD lo publica en `sinchi-165c8.web.app`.

La idea que hay que transmitir: **la especificación es lo primero que se
toca y lo último que se actualiza**, y cada criterio termina siendo una
prueba que corre en cada push.
