# Especificación: Prácticas por tema con corrección en el servidor

- **Id:** `004-practicas-correccion` · **Módulo:** `lib/features/assessment`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `enviarIntentoEvaluacion`, `generarPreguntas` (borradores para el admin)

## 1. Contexto y problema

Después de la clase el postulante debe practicar y saber qué falló. Si las
respuestas correctas viajan al celular, cualquiera las ve en el código; por
eso corrige el servidor. Cada respuesta es también evidencia para el modelo
del alumno (spec 005).

## 2. Historias de usuario

### HU-1 · Resolver la práctica de un tema (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | el tema tiene prácticas publicadas | las abro | se listan de básica a avanzada y las preguntas en su orden |
| CA-1.2 | respondí | envío | veo la corrección del servidor con el puntaje (0-100) y lo que falló |
| CA-1.3 | el servidor falla | envío | veo su mensaje y no pierdo mis respuestas |
| CA-1.4 | no respondí nada | envío | no se envía un intento vacío |
| CA-1.5 | no terminé la clase | abro la práctica | me pregunta si quiero empezar igual |
| CA-1.6 | el tema no tiene prácticas | — | lo indica |
| CA-1.7 | se cortó la red y la app reintenta | el servidor recibe el mismo `intentoId` | devuelve la corrección guardada, sin crear otro intento ni más evidencias |

### HU-2 · Mensaje del puma según el resultado (P3)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | acerté todo / casi todo / la mitad / pocas | veo el resultado | el puma felicita, señala la fallada, cuenta las falladas o da ánimo sin burlarse |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-004-1 | Corregir en Cloud Functions con las claves de `claves_preguntas` |
| RF-004-2 | Contar como no respondida una opción ajena a la pregunta |
| RF-004-3 | Fallar si una pregunta no tiene clave |
| RF-004-4 | Guardar intento, respuestas y evidencias por habilidad (o la habilidad general del tema) |
| RF-004-5 | Partir las escrituras en tandas y escribir el intento al final |
| RF-004-6 | Generar con IA borradores de preguntas para que el admin los revise (nunca se publican solos) |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-004-1 | Seguridad | El estudiante nunca lee `claves_preguntas` |
| RNF-004-2 | Seguridad | `intentos_evaluacion`, `respuestas`, `evidencias` solo las escribe el servidor |
| RNF-004-3 | Idempotencia | Id del intento al azar, seguro para Firestore, generado al empezar |
| RNF-004-4 | Usabilidad | Los errores internos no se muestran en crudo |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, CA-1.4, RNF-004-3 | `domain/services/practica_tema_service.dart` | `practica_tema_service_test.dart` |
| CA-1.2, 1.3, 1.5, 1.6 | `presentation/pages/practica_page.dart` | `practica_page_test.dart` |
| RNF-004-4 | `infrastructure/services/servicio_correccion_cloud_functions.dart` | `mensaje_error_correccion_test.dart`, `correccion_desde_mapa_test.dart` |
| CA-1.7, RF-004-1–5 | `functions/src/assessment/calificar.js`, `enviar_intento_evaluacion.js` | `functions/test/calificar.test.js` |
| CA-2.1 | `presentation/widgets/mensaje_puma.dart` | `test/core/voz_puma_test.dart` |
| RF-004-6 | `functions/src/contenido/generar_preguntas.js` | `functions/test/quiz.test.js` |
| RNF-004-1/2 | `firestore.rules` | `reglas/reglas.test.js` («claves…», «lo que escribe el servidor…») |
