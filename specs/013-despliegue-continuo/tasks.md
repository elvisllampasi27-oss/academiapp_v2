# Tareas: Despliegue continuo (CD)

- **Plan:** [`plan.md`](plan.md)

## Fase 1 · Preparación

- [x] T001 Rama `feat/013-despliegue-continuo`
- [x] T002 Actualizar la spec con CA-1.6 / RF-013-5 (figuras fuera de git)

## Fase 2 · Pruebas primero

- [x] T003 `tool/test/conservar_hosting.test.js`: `rutasAConservar` (prefijos, ya existentes, fuera de prefijo)
- [x] T004 [P] `urlPublica` con espacios y tildes
- [x] T005 [P] `versionPublicada` desde el canal y, si falta, desde releases
- [x] T006 [P] `listarRutas` con paginación y error HTTP
- [x] T007 `conservar` de punta a punta con fakes (descarga solo lo que falta)

## Fase 3 · Implementación

- [x] T008 `tool/conservar_hosting.js` hasta que pasen T003-T007
- [x] T009 `.github/workflows/cd.yml`
- [x] T010 [P] `docs/CD.md` (cuenta de servicio, roles, secreto, problemas comunes)

## Fase 4 · Cierre

- [x] T011 `npm test --prefix tool` en verde
- [x] T012 Trazabilidad en `spec.md`, estado «implementada»
- [ ] T013 Crear cuenta de servicio y secreto (Elvis, en Google Cloud y GitHub)
- [ ] T014 PR, CI verde, merge → primer CD; comprobar el sitio y guardar captura para el informe
