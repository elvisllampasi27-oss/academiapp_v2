# Despliegue continuo (CD)

Especificación: [`specs/013-despliegue-continuo`](../specs/013-despliegue-continuo/spec.md).

## Cómo funciona

1. Fusionas un PR a `main`.
2. Corre el **CI** (`ci.yml`): formato, análisis y todas las pruebas.
3. Si el CI queda en verde, corre el **CD** (`cd.yml`):
   - compila la app (`/app/`) y el panel (`/admin/`);
   - baja del sitio publicado las figuras de `/examenes/`, `/temas/` y
     `/video/` que no están en git (`tool/conservar_hosting.js`), para no
     borrarlas;
   - despliega Hosting, reglas de Firestore y Storage, e índices;
   - si el PR cambió algo en `functions/`, despliega también las funciones.
4. En **Actions → CD** queda el resumen; en **Environments → produccion**,
   el historial de despliegues.

También se puede correr a mano: Actions → CD → *Run workflow* (con la casilla
«Desplegar también las Cloud Functions» si hace falta).

## Configuración (una sola vez)

### 1. Cuenta de servicio en Google Cloud

Consola de Google Cloud, proyecto `sinchi-165c8` → **IAM y administración →
Cuentas de servicio → Crear cuenta de servicio**:

- Nombre: `github-cd`
- Roles:

| Rol | Para qué |
|---|---|
| Administrador de Firebase (Firebase Admin) | Hosting, reglas e índices |
| Administrador de Cloud Functions | Desplegar funciones |
| Administrador de Cloud Run | Las funciones v2 corren en Cloud Run |
| Administrador de Cloud Scheduler | `limpiarSubidasAportes` es programada |
| Usuario de cuenta de servicio | Desplegar funciones que corren con la cuenta por defecto |
| Visualizador de Secret Manager | Revisar que existan los secretos (Gemini, Culqi, correo) |
| Visualizador de claves de API | `firebase-tools` lo revisa al desplegar funciones |

Luego, en la cuenta creada → **Claves → Agregar clave → JSON**. Se descarga
un archivo `.json` (por ejemplo `sinchi-165c8-1a2b3c.json`). **Ese nombre
no está en `.gitignore`**: déjalo en Descargas, **nunca** dentro de la
carpeta del repo, y bórralo después del paso 2.

### 2. Secreto en GitHub

Repositorio → **Settings → Secrets and variables → Actions → New repository
secret**:

- Nombre: `FIREBASE_SERVICE_ACCOUNT_SINCHI`
- Valor: el contenido completo del `.json`.

## Problemas comunes

| Mensaje | Qué hacer |
|---|---|
| `google-github-actions/auth failed ... credentials_json` | Falta el secreto o está vacío |
| `Permission ... denied` / `does not have ... permission` | Agregar a `github-cd` el rol que nombra el mensaje |
| `Timeout after 10000` al desplegar funciones | Ya está `FUNCTIONS_DISCOVERY_TIMEOUT=60`; volver a correr el job |
| `Hosting respondió 403` en «Conservar figuras» | La cuenta no tiene Firebase Admin |
| Una función nueva pide confirmación para borrar otra | Con `--non-interactive` no se borra nada: borrarla a mano con `firebase functions:delete` |

## Lo que NO hace el CD

- No publica la app de Android (eso va por Play Console).
- No cambia secretos (`firebase functions:secrets:set` sigue siendo manual).
- No carga contenido (los scripts de `tool/` siguen siendo manuales).
