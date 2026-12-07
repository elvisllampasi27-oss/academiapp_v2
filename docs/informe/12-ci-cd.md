# 12. Integración y despliegue continuos (CI/CD)

Especificación del CD: [`specs/013-despliegue-continuo`](../../specs/013-despliegue-continuo/spec.md).
Guía de configuración: [`docs/CD.md`](../CD.md).

## 12.1 El camino de un cambio

```mermaid
flowchart LR
  R[Rama + PR] --> CI{CI<br/>ci.yml}
  R --> E2E{E2E<br/>e2e.yml}
  CI -- verde --> M[Merge a main<br/>Rebase and merge]
  E2E -- verde --> M
  M --> CI2{CI en main}
  CI2 -- verde --> CD[CD<br/>cd.yml]
  CD --> H[Hosting<br/>/app, /admin, páginas]
  CD --> RG[Reglas e índices]
  CD -. si cambió functions/ .-> FN[Cloud Functions]
  K6[Carga k6<br/>carga.yml, a mano] -.-> H
```

## 12.2 Los cuatro workflows

| Workflow | Cuándo corre | Qué hace | Tiempo típico |
|---|---|---|---|
| **CI** (`ci.yml`) | Cada PR y cada push a `main` | 3 trabajos en paralelo: **app** (formato, `flutter analyze`, `flutter test`), **node** (pruebas de `tool/` y `functions/`), **reglas** (pruebas de `firestore.rules` con el emulador) | 1-2 min |
| **E2E** (`e2e.yml`) | Cada PR y cada push a `main` | La app real en Chrome sin ventana; 4 flujos del alumno; guarda capturas | 2-3 min |
| **CD** (`cd.yml`) | Cuando el CI termina en verde sobre `main`, o a mano | Compila `/app/` y `/admin/`, rescata figuras que no están en git, despliega Hosting, reglas, índices y Storage; las funciones solo si cambiaron | 2,5-3,5 min |
| **Carga (k6)** (`carga.yml`) | Solo a mano, eligiendo escenario | Pruebas de carga contra producción (cap. 13) | 1-9 min |

## 12.3 Decisiones del CD

| Decisión | Por qué |
|---|---|
| Corre **después** del CI y sobre el mismo commit (`workflow_run` + `head_sha`) | Nunca se publica código que no pasó las pruebas |
| `concurrency: cd-produccion` sin cancelar | Dos merges seguidos se despliegan en orden, no a la vez |
| Funciones solo si cambió `functions/` | Más rápido y sin riesgo cuando el cambio es solo de la app |
| Rescata `/examenes/`, `/temas/` y `/video/` del sitio publicado (`tool/conservar_hosting.js`) | Esas figuras no están en git; un despliegue desde GitHub las habría borrado (hallazgo al planificar, CA-1.6) |
| Cuenta de servicio `github-cd` con 7 roles y la llave como secreto de GitHub | La llave nunca está en el repositorio; los permisos son solo los de desplegar |
| Entorno `produccion` en GitHub | Historial de despliegues y enlace al sitio en cada ejecución |

## 12.4 Evidencia

| Ejecución | Fecha | Resultado | Qué desplegó |
|---|---|---|---|
| CD #1 | 6 dic, 23:29 | ❌ → ✅ al reintentar (2 min 50 s) | Hosting, reglas, índices, storage. Falló la primera vez porque los roles estaban en otra cuenta de servicio; se corrigió en IAM sin tocar código |
| CD #2 | 7 dic, 00:02 | ✅ 3 min 33 s | Caché (spec 014): Hosting **y Cloud Functions** |
| CD #3 | 7 dic, 00:27 | ✅ 2 min 33 s | Corrección de caché por evidencia: solo Hosting |

Capturas: la página de cada ejecución (Actions → CD) muestra la tabla
«Despliegue a `sinchi-165c8`» con el commit, lo desplegado y el sitio.

PRs de esta etapa, todos con CI (y E2E desde #49) en verde antes de
fusionar: #48 SDD, #49 E2E, #50 k6, #51 resultados k6, #52 CD, #53 caché y
el de la corrección de caché.

## 12.5 Lo que no hace (todavía)

- Publicar la app de Android en Play Store (se hace desde Play Console).
- Un entorno de pruebas separado (*staging*): hoy se despliega directo a
  producción; las pruebas del CI y E2E son la red de seguridad.
