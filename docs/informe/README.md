# Informe del proyecto Sinchi

Cada criterio de la rúbrica tiene su capítulo y su evidencia en el
repositorio. El informe final (criterio 15) une estos capítulos.

| N° | Criterio | Capítulo | Evidencia en el repo | Estado |
|---|---|---|---|---|
| 1 | Identificación del problema y requerimientos | [01](01-problema-requerimientos.md) | `specs/001`–`012` | ✅ |
| 2 | Análisis y diseño del sistema | [02](02-analisis-diseno.md) | Diagramas de casos de uso, dominio, datos, secuencia y estado | ✅ |
| 3 | Arquitectura de alto y bajo nivel | [03](03-arquitectura.md) | C4, capas, clases, despliegue; `docs/ARQUITECTURA.md` | ✅ |
| 4 | Desarrollo basado en SDD | [`docs/SDD.md`](../SDD.md) | `.specify/`, `specs/` | ✅ |
| 5 | Pruebas unitarias e integración | [05](05-pruebas-unitarias-integracion.md) | 659 pruebas; cobertura 77,4 % en cada push (`tool/cobertura.js`) | ✅ |
| 6 | Pruebas End to End | [06](06-pruebas-e2e.md) | `integration_test/`, `.github/workflows/e2e.yml` | ✅ |
| 7 | Interfaz y experiencia de usuario | [07](07-interfaz-ux.md) | `docs/informe/capturas/` (26 capturas de la app y el panel) | ✅ |
| 8 | Escalabilidad del frontend y backend | [08](08-escalabilidad-front-back.md) | `functions/index.js` (0 → 10 instancias × 80), CDN, k6 hasta 200 alumnos | ✅ |
| 9 | Escalabilidad de la base de datos | [09](09-escalabilidad-bd.md) | Documentos resumen (220 → 2 lecturas), ids con significado, `firestore.indexes.json` | ✅ |
| 10 | Dominio, DNS y CDN | [10](10-dominio-dns-cdn.md) | `nslookup` y cabeceras (nodo CDN en Lima, HSTS); dominio propio en `specs/017` | ✅ |
| 11 | Caché | [11](11-cache.md) | `specs/014`, `firebase.json`, `functions/src/comun/plan.js` | ✅ |
| 12 | CI/CD | [12](12-ci-cd.md) | `.github/workflows/` (ci, e2e, cd, carga), `specs/013`, `docs/CD.md` | ✅ |
| 13 | Pruebas de carga k6 | [13](13-pruebas-carga.md) | `k6/`, `.github/workflows/carga.yml` | ✅ |
| 14 | Código fuente y base de datos en GitHub | [14](14-github-codigo-bd.md) | `firestore.rules`, `firestore.indexes.json`, `storage.rules`, seeds en `tool/`, flujo de PR | ✅ |
| 15 | Informe final | — | Documento que une todo | ⏳ |
| 16 | Presentación | — | Diapositivas y guion | ⏳ |

Los diagramas están en Mermaid: GitHub los dibuja al abrir cada archivo.
