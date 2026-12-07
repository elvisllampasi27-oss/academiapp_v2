# Informe del proyecto Sinchi

Cada criterio de la rúbrica tiene su capítulo y su evidencia en el
repositorio. El informe final (criterio 15) une estos capítulos.

| N° | Criterio | Capítulo | Evidencia en el repo | Estado |
|---|---|---|---|---|
| 1 | Identificación del problema y requerimientos | [01](01-problema-requerimientos.md) | `specs/001`–`012` | ✅ |
| 2 | Análisis y diseño del sistema | [02](02-analisis-diseno.md) | Diagramas de casos de uso, dominio, datos, secuencia y estado | ✅ |
| 3 | Arquitectura de alto y bajo nivel | [03](03-arquitectura.md) | C4, capas, clases, despliegue; `docs/ARQUITECTURA.md` | ✅ |
| 4 | Desarrollo basado en SDD | [`docs/SDD.md`](../SDD.md) | `.specify/`, `specs/` | ✅ |
| 5 | Pruebas unitarias e integración | 05 (pendiente) | `test/`, `functions/test/`, `tool/test/`, `reglas/` | ⏳ falta cobertura |
| 6 | Pruebas End to End | 06 (pendiente) | `specs/015` → `integration_test/` | ⏳ |
| 7 | Interfaz y experiencia de usuario | 07 (pendiente) | capturas | ⏳ |
| 8 | Escalabilidad del frontend y backend | 08 (pendiente) | Hosting/CDN, Functions serverless | ⏳ |
| 9 | Escalabilidad de la base de datos | 09 (pendiente) | Firestore, índices, ids con significado | ⏳ |
| 10 | Dominio, DNS y CDN | 10 (pendiente) | `specs/017` | ⏳ |
| 11 | Caché | 11 (pendiente) | `specs/014`, `firebase.json` | ⏳ |
| 12 | CI/CD | 12 (pendiente) | `.github/workflows/`, `specs/013` | ⏳ falta CD |
| 13 | Pruebas de carga k6 | 13 (pendiente) | `specs/016` → `k6/` | ⏳ |
| 14 | Código fuente y base de datos en GitHub | 14 (pendiente) | reglas, índices, seeds en `tool/` | ⏳ |
| 15 | Informe final | — | Documento que une todo | ⏳ |
| 16 | Presentación | — | Diapositivas y guion | ⏳ |

Los diagramas están en Mermaid: GitHub los dibuja al abrir cada archivo.
