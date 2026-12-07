# Tareas: Caché de la web y del servidor

- **Plan:** [`plan.md`](plan.md)

## Fase 1 · Preparación

- [x] T001 Rama `feat/014-cache`
- [x] T002 Ajustar la spec: sin `immutable` para el código (nombres sin huella)

## Fase 2 · Pruebas primero (fallaron: 3 en Hosting, 1 en Functions)

- [x] T003 `tool/test/cache_hosting.test.js`: imágenes 7 días, código `no-cache`, páginas `no-cache`, CORS, sin reglas que se pisen
- [x] T004 [P] `functions/test/plan.test.js`: una lectura por minuto, relee al minuto, copia por base

## Fase 3 · Implementación

- [x] T005 `firebase.json` hasta que pase T003
- [x] T006 `functions/src/comun/plan.js` hasta que pase T004

## Fase 4 · Cierre

- [x] T007 `npm test --prefix tool` y `npm test --prefix functions` en verde
- [x] T008 Trazabilidad en la spec
- [ ] T009 PR → CI → merge → el CD despliega Hosting y funciones
- [ ] T010 Verificar con `curl -I` y DevTools; capturas para el informe
