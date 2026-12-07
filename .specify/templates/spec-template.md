# Especificación: [NOMBRE DE LA FUNCIONALIDAD]

- **Id:** `NNN-nombre-corto` · **Rama:** `feat/NNN-nombre-corto`
- **Estado:** borrador | aprobada | implementada | retroactiva
- **Fecha:** AAAA-MM-DD · **Autor:** [nombre]
- **Pedido original:** «[lo que pidió el usuario o el docente, con sus palabras]»

> La especificación dice **qué** y **por qué**. Nada de clases, colecciones
> ni librerías: eso va en `plan.md`.

## 1. Contexto y problema

[Quién tiene el problema, cuándo le pasa y qué pierde hoy.]

## 2. Historias de usuario

### HU-1 · [título] (prioridad P1)

Como **[rol: postulante | docente | administrador]** quiero **[acción]**
para **[beneficio]**.

**Criterios de aceptación**

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | [situación] | [acción] | [resultado observable] |
| CA-1.2 | | | |

### HU-2 · [título] (prioridad P2)

...

## 3. Requisitos funcionales

| Id | El sistema debe… | Historia |
|---|---|---|
| RF-NNN-1 | | HU-1 |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito medible |
|---|---|---|
| RNF-NNN-1 | Rendimiento | |
| RNF-NNN-2 | Seguridad | |

## 5. Casos límite

- [¿Qué pasa sin red? ¿Con plan en pausa? ¿Domingo? ¿Dos toques seguidos?]

## 6. Fuera de alcance

- [Lo que NO se hará ahora, para que no crezca sola.]

## 7. Preguntas abiertas

- [NECESITA ACLARACIÓN: ...]

## 8. Trazabilidad (se llena al implementar)

| Requisito / criterio | Código | Prueba |
|---|---|---|
| CA-1.1 | `lib/...` | `test/...` |
