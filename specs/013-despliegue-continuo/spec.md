# Especificación: Despliegue continuo (CD)

- **Id:** `013-despliegue-continuo` · **Rama:** `feat/013-despliegue-continuo`
- **Estado:** implementada (spec 6 dic 2026; plan, tareas y código después)
- **Pedido original:** «Que lo que se fusiona a main llegue solo a producción, sin desplegar a mano.»

## 1. Contexto y problema

Hoy el CI revisa cada pull request, pero el despliegue es manual
(`flutter build web` dos veces y `firebase deploy` desde la PC del
administrador). Eso depende de una sola computadora, se olvida, y puede
publicar código que no pasó por el CI o desplegar al proyecto equivocado.

## 2. Historias de usuario

### HU-1 · Publicar al fusionar (P1)

Como **desarrollador** quiero que al fusionar a `main` se publique la app, el
panel, las reglas y las funciones, para no depender de mi PC.

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | un PR con el CI en verde | se fusiona a `main` | se compilan `/app/` y `/admin/` y se despliegan Hosting, reglas e índices al proyecto `sinchi-165c8` |
| CA-1.2 | el CI falla en `main` | — | no se despliega nada |
| CA-1.3 | cambió algo en `functions/` | se fusiona | también se despliegan las funciones |
| CA-1.4 | no cambió `functions/` | se fusiona | las funciones no se tocan (más rápido y sin riesgo) |
| CA-1.5 | el despliegue terminó | abro el resumen del workflow | veo qué se desplegó y la URL |
| CA-1.6 | en producción hay figuras en `/examenes/`, `/temas/` o `/video/` que no están en git | el CD despliega Hosting | esas figuras siguen publicadas (no se borran) |

### HU-2 · Desplegar a mano si hace falta (P3)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | — | ejecuto el workflow a mano desde GitHub | despliega lo mismo que en CA-1.1 |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-013-1 | Ejecutar el CD solo después de que el CI pase sobre el mismo commit |
| RF-013-2 | Compilar con la misma versión de Flutter que el CI (3.47.7) |
| RF-013-3 | Desplegar siempre a `sinchi-165c8`, explícito en el comando |
| RF-013-4 | Detectar cambios en `functions/` para decidir si desplegarlas |
| RF-013-5 | Antes de desplegar Hosting, descargar del sitio publicado los archivos de `/examenes/`, `/temas/` y `/video/` que no estén en la compilación |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-013-1 | Seguridad | La credencial es una cuenta de servicio guardada como secreto de GitHub; nunca en el repo |
| RNF-013-2 | Seguridad | La cuenta de servicio tiene solo los roles necesarios para desplegar |
| RNF-013-3 | Rendimiento | Un despliegue sin funciones termina en menos de 10 minutos |
| RNF-013-4 | Concurrencia | Dos despliegues no corren a la vez (`concurrency`) |

## 5. Casos límite

- **Descubierto al planificar (6 dic):** `hosting/examenes/` y `hosting/temas/` están en
  `.gitignore` (se generan en la PC con `tool/`). Un despliegue de Hosting reemplaza
  el sitio entero, así que desde GitHub las borraría. Por eso se agregaron CA-1.6 y RF-013-5.

- Dos merges seguidos: el segundo espera al primero.
- Falla el despliegue de funciones: Hosting ya quedó publicado; el job queda en rojo y se ve en GitHub.

## 6. Fuera de alcance

- Entorno de *staging* separado (se anota como mejora).
- Publicar la app de Android en Play Store.

## 7. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1–1.5, RF-013-1–4, RNF-013-4 | `.github/workflows/cd.yml` | ejecución del workflow en GitHub Actions (evidencia en el informe, cap. 12) |
| CA-1.6, RF-013-5 | `tool/conservar_hosting.js` | `tool/test/conservar_hosting.test.js` |
| CA-2.1 | `.github/workflows/cd.yml` (`workflow_dispatch`) | ejecución manual |
| RNF-013-1/2 | secreto `FIREBASE_SERVICE_ACCOUNT_SINCHI`, roles en `docs/CD.md` | — |
