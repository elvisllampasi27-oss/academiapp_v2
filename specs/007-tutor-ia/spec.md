# Especificación: Tutor con IA por tema

- **Id:** `007-tutor-ia` · **Módulo:** `lib/features/tutor`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `preguntarTutor` (Gemini)

## 1. Contexto y problema

En provincia pocos postulantes pueden pagar un profesor particular para sus
dudas. Un tutor con IA que conoce el tema que está estudiando (sus
contenidos y el material cargado por la academia) resuelve dudas al momento,
con un límite diario para controlar el costo.

## 2. Historias de usuario

### HU-1 · Preguntar una duda (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | estoy en un tema | escribo mi duda | veo la respuesta y las dudas que me quedan hoy |
| CA-1.2 | — | espera la respuesta | la esfera indica que está buscando y luego lee la respuesta en voz alta |
| CA-1.3 | la respuesta tiene fórmulas | se lee en voz | fracciones, potencias y raíces se dicen como se leen y sin marcas de formato |
| CA-1.4 | gasté mis dudas (3 gratis / 20 Premium) | pregunto | el servidor me lo dice con un mensaje claro |
| CA-1.5 | el servidor falla | — | veo el error y la conversación sigue |
| CA-1.6 | pregunta vacía | envío | se ignora |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-007-1 | Armar las instrucciones con el tema, sus contenidos y `material_tutor` |
| RF-007-2 | Enviar solo los últimos turnos del historial y validar que no esté manipulado |
| RF-007-3 | Contar el límite diario por la fecha de Lima en `uso_tutor` |
| RF-007-4 | Si el modelo principal está saturado, responder con el de respaldo; ante otros errores (400) no probar el respaldo |
| RF-007-5 | Cortar con error claro si Gemini no responde a tiempo (504) o falla la red (503) |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-007-1 | Seguridad | La clave de Gemini vive como secreto de Functions; nunca en la app |
| RNF-007-2 | Costo | Límite diario configurable desde el panel (`config/academia`) |
| RNF-007-3 | Disponibilidad | Modelo de respaldo ante saturación (429) |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, 1.5, 1.6, RF-007-2 | `presentation/conversacion_tutor.dart` | `test/features/tutor/presentation/conversacion_tutor_test.dart` |
| CA-1.2, 1.3 | `presentation/widgets/panel_tutor.dart`, `lib/core/` (esfera, voz) | `panel_tutor_test.dart`, `test/core/esfera_de_puntos_test.dart` |
| CA-1.4, RF-007-1/3 | `functions/src/tutor/consulta.js`, `preguntar_tutor.js`, `functions/src/comun/plan.js` | `functions/test/consulta.test.js`, `functions/test/plan.test.js` |
| RF-007-4/5, RNF-007-3 | `functions/src/tutor/proveedores/` | `functions/test/gemini.test.js` |
