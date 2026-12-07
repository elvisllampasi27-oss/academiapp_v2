# Especificación: Despliegue continuo (CD)

- **Id:** `013-despliegue-continuo` · **Rama:** `feat/013-despliegue-continuo`
- **Estado:** aprobada (SDD: escrita antes del código, 6 dic 2026)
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

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-013-1 | Seguridad | La credencial es una cuenta de servicio guardada como secreto de GitHub; nunca en el repo |
| RNF-013-2 | Seguridad | La cuenta de servicio tiene solo los roles necesarios para desplegar |
| RNF-013-3 | Rendimiento | Un despliegue sin funciones termina en menos de 10 minutos |
| RNF-013-4 | Concurrencia | Dos despliegues no corren a la vez (`concurrency`) |

## 5. Casos límite

- Dos merges seguidos: el segundo espera al primero.
- Falla el despliegue de funciones: Hosting ya quedó publicado; el job queda en rojo y se ve en GitHub.

## 6. Fuera de alcance

- Entorno de *staging* separado (se anota como mejora).
- Publicar la app de Android en Play Store.
