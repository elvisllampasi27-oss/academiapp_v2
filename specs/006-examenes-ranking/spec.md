# Especificación: Exámenes pasados, examen semanal y ranking

- **Id:** `006-examenes-ranking` · **Módulo:** `lib/features/exams`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `revisarPreguntaExamen`, `estadoExamenSemanal`, `iniciarSimulacro`, `enviarSimulacro`, `rankingSemanal`, `historialExamenesSemanales`

## 1. Contexto y problema

El examen de admisión se aprueba compitiendo. El postulante necesita
practicar con exámenes reales pasados y medirse cada semana con un examen
con tiempo, un solo intento y un ranking, como en el examen de verdad.

## 2. Historias de usuario

### HU-1 · Exámenes pasados (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | un examen pasado | respondo una pregunta | el servidor me dice la correcta y muestra la solución |

### HU-2 · Examen semanal (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | estoy en mi semana N (lunes a domingo, hora de Lima) | llega el sábado | se abre el examen de la semana N, hasta el sábado siguiente |
| CA-2.2 | — | lo empiezo | me pide confirmar porque es **un solo intento** y con tiempo |
| CA-2.3 | ya lo di | vuelvo | no puedo darlo otra vez y veo mi nota |
| CA-2.4 | llegan dos envíos a la vez | — | se guarda una sola corrección (la primera) |
| CA-2.5 | fuera de fecha | intento abrirlo | veo el aviso del servidor |
| CA-2.6 | se acabó el tiempo | — | el envío automático vale hasta el vencimiento más un margen |

### HU-3 · Ranking e historial (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | di el examen | abro el ranking | veo el top 10 con nombres cortos («Ana Q.») y mi puesto |
| CA-3.2 | — | se ordena | más nota, luego menos tiempo, luego quién terminó antes |
| CA-3.3 | no di el examen | abro el ranking | dice que aún no hay ranking para mí |
| CA-3.4 | — | abro el historial | veo notas por semana; las cerradas sin dar cuentan 0; el promedio; lo abierto no cuenta |
| CA-3.5 | mi plan estuvo en pausa | — | solo cuentan los exámenes de antes de la pausa |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-006-1 | Calcular la semana académica y el examen que le toca a cada alumno según su inicio |
| RF-006-2 | Crear el intento semanal con id fijo `{uid}__{examen}` usando `create()` (falla si existe) |
| RF-006-3 | Corregir en una transacción; contar por sección; no respondidas = incorrectas |
| RF-006-4 | Exigir Premium (o prueba) para el examen semanal según `config/academia` |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-006-1 | Seguridad | El estudiante no ve preguntas ni claves semanales antes de tiempo |
| RNF-006-2 | Concurrencia | Un intento por semana aunque lleguen dos llamadas a la vez |
| RNF-006-3 | Privacidad | El ranking muestra nombres cortos |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1 | `presentation/pages/practica_examen_page.dart` | `test/features/exams/examenes_test.dart` |
| CA-2.1, 2.6, RF-006-1/3 | `functions/src/examenes/reglas.js`, `funciones.js` | `functions/test/examenes.test.js` |
| CA-2.2, 2.3, 3.1, 3.3 | `presentation/pages/simulacro_page.dart`, `ranking_semanal_page.dart` | `test/features/exams/ranking_semanal_test.dart` |
| CA-2.5, 3.4 | `presentation/pages/examenes_page.dart` | `examenes_test.dart` |
| CA-3.2 | `functions/src/examenes/`, `lib/admin/ranking/` | `functions/test/examenes.test.js`, `test/admin/ranking_admin_test.dart` |
| CA-3.4, 3.5 | `functions/src/examenes/historial.js` | `functions/test/historial_examenes.test.js` |
| RNF-006-1 | `firestore.rules` | `reglas/reglas.test.js` («examen semanal…») |
