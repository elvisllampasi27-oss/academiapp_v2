# Tareas: Pruebas de carga con k6

- **Plan:** [`plan.md`](plan.md)
- `[P]` = se puede hacer en paralelo con la anterior.
- Las pruebas van **antes** que el código que las hace pasar.

## Fase 1 · Preparación

- [x] T001 Rama `feat/016-pruebas-carga-k6`
- [x] T002 Aclarar la spec (§6) antes del código

## Fase 2 · Pruebas primero

- [x] T003 `k6/test/cache_navegador.test.js`: fresco no pide, vencido revalida con ETag, no-cache siempre revalida, 304 renueva, cabeceras sin importar mayúsculas
- [x] T004 [P] `k6/test/resumen.test.js`: tabla con p95 de Hosting y función, fallos, caché y umbrales

## Fase 3 · Implementación

- [x] T005 `k6/lib/cache_navegador.js` hasta que pase T003
- [x] T006 `k6/lib/resumen.js` hasta que pase T004
- [x] T007 `k6/lib/flujo.js`: login, visita, umbrales, resumen
- [x] T008 [P] `k6/humo.js`, `carga.js`, `estres.js`, `pico.js`
- [x] T009 `.github/workflows/carga.yml` (manual, un escenario, artefacto)
- [x] T010 [P] `k6/README.md` y `docs/informe/13-pruebas-carga.md`

## Fase 4 · Ejecución (Elvis)

- [ ] T011 Crear la cuenta de prueba en la app y los secretos `K6_CORREO` y `K6_CLAVE`
- [ ] T012 Correr **humo**; si pasa, carga → pico → estrés
- [ ] T013 Bajar los artefactos y llenar los números del capítulo 13
