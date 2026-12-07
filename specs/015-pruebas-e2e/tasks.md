# Tareas: Pruebas de punta a punta (E2E)

- **Plan:** [`plan.md`](plan.md)
- `[P]` = se puede hacer en paralelo con la anterior.

## Fase 1 · Preparación

- [x] T001 Rama `feat/015-pruebas-e2e`
- [x] T002 Aclarar la spec (§6) antes del código
- [ ] T003 `pubspec.yaml`: `integration_test` y `flutter_driver` (sdk) en `dev_dependencies`

## Fase 2 · Andamiaje

- [ ] T004 `integration_test/apoyo/sinchi_falso.dart`: `Dependencias` falso con escenarios `nuevo`, `conPlan`, `enPausa`
- [ ] T005 [P] `integration_test/apoyo/acciones.dart`: esperar sin `pumpAndSettle`, tocar, escribir, pestañas, capturas
- [ ] T006 [P] `test_driver/integration_test.dart`: guarda capturas en `build/capturas_e2e/`

## Fase 3 · Flujos

- [ ] T007 E2E-1 registro → plan → Inicio
- [ ] T008 E2E-2 Cursos → tema → quiz → corrección → Inicio con ruta
- [ ] T009 E2E-3 examen semanal → nota → ranking
- [ ] T010 E2E-4 plan en pausa → Premium
- [ ] T011 E2E-5 panel (siguiente iteración, spec propia)

## Fase 4 · CI y cierre

- [ ] T012 `.github/workflows/e2e.yml` (Chrome + chromedriver, artefacto con capturas)
- [ ] T013 `flutter pub get` en la PC y commitear `pubspec.lock`
- [ ] T014 Correr en el celular: `flutter test integration_test -d <id>`
- [ ] T015 PR con CI y E2E en verde; guardar capturas para el informe (cap. 6)
