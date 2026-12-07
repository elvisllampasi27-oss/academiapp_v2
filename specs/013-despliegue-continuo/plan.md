# Plan técnico: Despliegue continuo (CD)

- **Especificación:** [`spec.md`](spec.md)
- **Fecha:** 2026-12-06

## 1. Resumen técnico

Un workflow nuevo, `.github/workflows/cd.yml`, se dispara cuando el CI
termina en verde sobre `main` (`workflow_run`) o a mano (`workflow_dispatch`).
Compila la app y el panel, recupera las figuras publicadas que no están en
git, despliega Hosting, reglas e índices y, si cambió `functions/`, las
funciones. Se autentica con una cuenta de servicio guardada como secreto.

## 2. Contexto técnico

| Tema | Decisión |
|---|---|
| Disparador | `workflow_run` del workflow `CI` (rama `main`, evento `push`, conclusión `success`) + `workflow_dispatch` |
| Compilación | `subosito/flutter-action@v2`, Flutter 3.47.7 (igual que el CI) |
| Credencial | `google-github-actions/auth@v2` con el secreto `FIREBASE_SERVICE_ACCOUNT_SINCHI` (JSON) |
| Despliegue | `firebase-tools` con `--project sinchi-165c8 --non-interactive` |
| Funciones | Solo si `git diff HEAD~1 HEAD -- functions/` tiene cambios (los PR se fusionan con *squash*: un commit por PR) |
| Figuras fuera de git | Script `tool/conservar_hosting.js` (Node 22, API REST de Firebase Hosting) |
| Entorno de GitHub | `produccion`, con la URL del sitio (queda el historial de despliegues) |

## 3. Revisión contra la constitución

| Artículo | ¿Cumple? | Nota |
|---|---|---|
| I. La especificación manda | ✅ | Spec actualizada con CA-1.6 al descubrir el caso de las figuras |
| II. Dominio sin Firebase | ✅ | No toca el dominio de la app |
| III. El servidor decide plata y notas | ✅ | Sin cambios |
| IV. Reglas niegan lo no declarado | ✅ | Las reglas que se despliegan son las que el CI ya probó |
| V. Pruebas y CI verde | ✅ | El CD solo corre después de un CI verde; el script tiene pruebas con `node --test` |
| VI. Fallar cerrado | ✅ | Si no se puede listar el sitio publicado, el script falla y **no** se despliega Hosting |
| VII. Rastro | ✅ | Cada despliegue queda en Actions y en el entorno `produccion` |
| VIII. Pensado para el postulante | ✅ | Menos errores humanos al publicar |
| IX. Simple antes que ingenioso | ✅ | Un workflow y un script; sin herramientas nuevas |
| X. Costos bajo control | ✅ | Funciones solo si cambiaron; `concurrency` evita despliegues dobles |

## 4. Diseño

### Flujo

```mermaid
flowchart TD
  M[merge a main] --> CI[CI: format, analyze, pruebas]
  CI -->|rojo| X[No se despliega]
  CI -->|verde| CD[CD]
  CD --> B1[flutter build web --base-href /app/]
  CD --> B2[flutter build web -t lib/main_admin.dart --base-href /admin/]
  B1 & B2 --> C[conservar_hosting.js<br/>baja /examenes /temas /video del sitio vivo]
  C --> D1[deploy hosting, reglas, índices, storage]
  D1 --> Q{¿cambió functions/?}
  Q -->|sí| D2[deploy functions]
  Q -->|no| R[Resumen]
  D2 --> R
```

### `tool/conservar_hosting.js`

1. Obtiene un token con la credencial por defecto (la deja `google-github-actions/auth`).
2. `GET /v1beta1/sites/{sitio}/channels/live` → versión publicada
   (`release.version.name`); si no viene, la toma de
   `GET /v1beta1/sites/{sitio}/channels/live/releases?pageSize=1`.
3. `GET /v1beta1/{version}/files` (con `pageToken`) → rutas publicadas.
4. Filtra las que empiezan con un prefijo conservado y **no** existen en `hosting/`.
5. Las descarga desde `https://{sitio}.web.app{ruta}` (8 a la vez) y las
   escribe en `hosting/`. Si una descarga falla, termina con error.

Funciones puras (probadas): `rutasAConservar`, `urlPublica`, `versionPublicada`,
`listarRutas` (con `fetch` inyectado).

### Archivos

| Archivo | Cambio |
|---|---|
| `.github/workflows/cd.yml` | nuevo |
| `tool/conservar_hosting.js` | nuevo |
| `tool/test/conservar_hosting.test.js` | nuevo |
| `docs/CD.md` | nuevo: cuenta de servicio, secreto y cómo leer un despliegue |

## 5. Estrategia de pruebas

| Nivel | Qué | Dónde |
|---|---|---|
| Unitaria | Filtro de rutas, URL con espacios y tildes, versión desde canal o desde releases, paginación, error si no hay respuesta | `tool/test/conservar_hosting.test.js` |
| Integración | Conservar de punta a punta con `fetch` y disco falsos | mismo archivo |
| Sistema | Primer despliegue real tras el merge; revisar que `/temas/...` sigue respondiendo | Actions + navegador |

## 6. Despliegue

Antes de fusionar este PR: crear la cuenta de servicio y el secreto
(`docs/CD.md`). Si el secreto no existe, el primer CD falla en el paso de
autenticación sin tocar producción.
