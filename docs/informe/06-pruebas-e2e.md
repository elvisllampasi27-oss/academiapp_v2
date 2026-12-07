# 6. Pruebas de punta a punta (E2E)

Especificación: [`specs/015-pruebas-e2e`](../../specs/015-pruebas-e2e/spec.md)
(spec → plan → tareas → código, en ese orden en el historial de git).

## 6.1 Qué es una prueba E2E aquí

Las pruebas unitarias prueban una pieza (el BKT, el calendario); las de
widgets, una pantalla con datos falsos. La prueba **de punta a punta**
arranca la app entera desde su raíz (`AcademiApp`, la misma que usa
`lib/main.dart`) y la recorre tocando la pantalla como un postulante:
bienvenida, registro, plan, cursos, tema, quiz, exámenes, ranking, Premium.

La única diferencia con producción es el contenedor de dependencias: en vez
de `Dependencias.firebase()` recibe uno armado con datos en memoria
(`integration_test/apoyo/sinchi_falso.dart`). Esto es posible gracias a la
arquitectura (cap. 3): ninguna pantalla crea sus repositorios; todos entran
por `Dependencias`.

```mermaid
flowchart LR
  T[flujos_alumno_test.dart] -->|toca y lee la pantalla| APP[AcademiApp real<br/>pantallas, navegación, dominio, BKT]
  APP --> DEP[Dependencias de prueba]
  DEP --> F[(Datos en memoria<br/>auth, matrícula, temario,<br/>servidor de corrección, exámenes)]
  T -. verifica lo que recibió .-> F
```

## 6.2 Flujos

| Id | Flujo | Comprueba |
|---|---|---|
| E2E-1 | Postulante nuevo: bienvenida → Crear cuenta → formulario (con carrera) → plan preparado → Inicio | Registro, perfil con carrera, `prepararCuenta` llamado una vez, Inicio con «Tu ruta de hoy» |
| E2E-2 | Cursos → Álgebra → Polinomios → quiz → responde (1 bien, 1 mal) → corrección → Inicio | La corrección la hace el «servidor» (una llamada), se guardan 2 evidencias, el BKT arma la ruta y el Inicio deja de pedir practicar |
| E2E-3 | Exámenes → confirmar el único intento → responder → Terminar → nota → ranking | Diálogo de un solo intento, «2 de 2 correctas», un solo envío, puesto en el ranking |
| E2E-4 | Alumno con la prueba vencida → Inicio en pausa → Premium | Tarjeta de pausa, sin «Tu ruta de hoy», página de pago (en la web, Culqi con S/ 29) |

## 6.3 Decisiones técnicas

- **Sin `pumpAndSettle`.** La app tiene animaciones que no terminan (fondo de
  puntos, esfera del tutor). `apoyo/acciones.dart` avanza cuadro a cuadro
  hasta que aparece lo buscado, con 30 s de límite.
- **Fecha real.** Los datos se arman respecto a hoy (lunes de esta semana,
  prueba vencida hace 7 días), así las pruebas pasan cualquier día.
- **Pestañas en `IndexedStack`.** Se toca solo lo que de verdad recibe el
  toque (`hitTestable`), no el texto de una pestaña oculta.
- **Sin video en E2E-2.** YouTube dentro de la prueba dependería de la red;
  el seguimiento del video ya tiene sus pruebas propias.

## 6.4 Cómo correrlas

En el celular (depuración USB o inalámbrica), desde la carpeta del proyecto:

```powershell
flutter devices
flutter test integration_test -d <id-del-celular>
```

Con capturas en la PC (`build\capturas_e2e\`):

```powershell
flutter drive --driver=test_driver/integration_test.dart `
  --target=integration_test/flujos_alumno_test.dart `
  -d <id-del-celular> --dart-define=CAPTURAS=true
```

En GitHub corre solo en cada pull request y en cada push a `main`
(`.github/workflows/e2e.yml`): Chrome sin ventana, tamaño de celular
(430×932). Las capturas quedan en el artefacto **capturas-e2e** de cada
ejecución (Actions → E2E → la ejecución → Artifacts).

## 6.5 Evidencia

| Evidencia | Dónde |
|---|---|
| Ejecución verde | Actions → E2E (captura de pantalla del check) |
| Capturas de cada paso | Artefacto `capturas-e2e`: `e2e1_1_bienvenida.png` … `e2e4_2_premium.png` |
| Video corto en el celular | Grabar la pantalla mientras corre `flutter test integration_test` |

## 6.6 Pendiente

- E2E-5 (panel publica un aviso): siguiente iteración, con su propia spec.
- E2E contra los emuladores de Firebase (reglas y funciones reales): mejora
  futura.
