# Tareas: [NOMBRE]

- **Plan:** [`plan.md`](plan.md)
- `[P]` = se puede hacer en paralelo con la anterior.
- Las pruebas van **antes** que el código que las hace pasar.

## Fase 1 · Preparación

- [ ] T001 Crear la rama `feat/NNN-nombre-corto`

## Fase 2 · Pruebas primero (deben fallar)

- [ ] T002 Prueba unitaria del dominio para CA-1.1 en `test/features/.../..._test.dart`
- [ ] T003 [P] Prueba de widget para CA-1.2
- [ ] T004 [P] Prueba de reglas si hay colección nueva

## Fase 3 · Implementación

- [ ] T005 Entidad / servicio de dominio en `lib/features/.../domain/`
- [ ] T006 Repositorio Firestore en `infrastructure/`
- [ ] T007 Pantalla o widget en `presentation/`
- [ ] T008 Registrar en `lib/app/dependencias.dart`
- [ ] T009 [P] Sección del panel en `lib/admin/...`

## Fase 4 · Cierre

- [ ] T010 `dart format lib test && flutter analyze && flutter test` en verde
- [ ] T011 Llenar la tabla de trazabilidad de `spec.md` y cambiar su estado a «implementada»
- [ ] T012 Pull request; CI verde; fusionar (el CD despliega)
