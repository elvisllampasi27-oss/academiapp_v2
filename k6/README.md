# Pruebas de carga con k6

Especificación: [`specs/016-pruebas-carga-k6`](../specs/016-pruebas-carga-k6/spec.md).
Prueban **producción** (`sinchi-165c8`): se corren a mano, una a la vez y
**siempre primero `humo`**.

| Script | Qué simula | Duración |
|---|---|---|
| `humo.js` | 2 alumnos | 1 min |
| `carga.js` | Un día normal: 50 alumnos a la vez | 6,5 min |
| `pico.js` | Sábado: de 10 a 150 alumnos en 30 s | 2,5 min |
| `estres.js` | De 50 en 50 hasta 200, para ver dónde se degrada | 8,5 min |

Cada alumno virtual (`lib/flujo.js`) a veces entra por la portada, abre la
app (`/app/`) y pide `estadoExamenSemanal`, con su propia caché de navegador
(`lib/cache_navegador.js`): lo que sigue fresco no lo vuelve a pedir y lo
vencido lo revalida (304).

## Una sola vez: la cuenta de prueba

1. En `https://sinchi-165c8.web.app/app/` crea una cuenta solo para esto (por
   ejemplo `carga.k6@sinchi.pe`, nombre «Prueba de carga»). La app le da su
   matrícula con prueba gratis.
2. En GitHub: **Settings → Secrets and variables → Actions → New repository
   secret**: `K6_CORREO` (el correo) y `K6_CLAVE` (la contraseña).

Sin esos secretos la prueba mide solo Hosting (no la función).

## En GitHub (recomendado)

**Actions → Carga (k6) → Run workflow → escenario → Run.**

Al terminar:

- La tabla de resultados aparece en la página de la ejecución (Summary).
- El artefacto `resultados-k6-<escenario>` trae `<escenario>.md`,
  `<escenario>.json` y `<escenario>.html` (reporte con gráficos de k6).

## En la PC (Windows), para medir desde Ayacucho

```powershell
winget install k6 --source winget
cd C:\Users\elvis\Downloads\academiapp-v2
$env:K6_CORREO = "carga.k6@sinchi.pe"
$env:K6_CLAVE = Read-Host "Clave de la cuenta de prueba"
$env:K6_WEB_DASHBOARD = "true"
$env:K6_WEB_DASHBOARD_EXPORT = "k6/resultados/humo-ayacucho.html"
k6 run k6/humo.js
```

Siempre desde la carpeta del proyecto (los resultados van a `k6/resultados/`).
Con la conexión de una casa, no pases de `humo`: el límite sería tu internet,
no Sinchi.

## Pruebas de la lógica

```powershell
npm test --prefix k6
```
