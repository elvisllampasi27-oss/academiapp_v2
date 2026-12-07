# 1. Identificación del problema y requerimientos

## 1.1 Problema

Los postulantes a la Universidad Nacional de San Cristóbal de Huamanga
(UNSCH) se preparan, en su mayoría, en academias presenciales de Huamanga.
Eso deja fuera a quien vive lejos, trabaja o no puede pagar la mensualidad,
y aun dentro de la academia todos siguen el mismo ritmo aunque cada uno
falle en cosas distintas.

En concreto, el postulante:

1. **No sabe qué estudiar cada día** ni cuánto le falta del temario.
2. **Practica sin saber en qué falla**: resuelve preguntas sueltas, pero
   nadie le dice qué habilidad reforzar.
3. **No se mide contra otros** antes del examen real, que es competitivo.
4. **Se queda con dudas** fuera del horario de clase.
5. **Estudia desde el celular** y con datos móviles, en equipos de gama baja.

Y la academia (una sola persona administrando) necesita publicar contenido,
cobrar, moderar a docentes y ver el avance de cada alumno sin escribir
código ni entrar a la consola de Firebase.

## 1.2 Solución propuesta: Sinchi

Una app (Android y web) con un **plan diario personalizado** según la fecha
en que el alumno empieza, **clases cortas por tema**, **prácticas corregidas
por el servidor**, un **modelo del alumno (BKT)** que recomienda qué reforzar,
**examen semanal con ranking**, un **tutor con IA** que conoce el tema, y un
**panel web** para la academia. Prueba gratis y Premium de pago único
(S/ 29 por 90 días).

## 1.3 Alcance

| Dentro | Fuera |
|---|---|
| Ciclo de preparación por versiones académicas (2027-I: 6 áreas, 17 cursos, 205 temas, 73 días) | Postulación oficial a la UNSCH (Sinchi no está afiliada a la universidad) |
| App del alumno en Android y web | iOS |
| Panel web de administración | Varias academias en la misma instancia |
| Pagos web (Culqi), Yape/Plin manual, Google Play Billing | Suscripciones con renovación automática |
| Docentes invitados (clases, en vivos, Aportes) con moderación | Chat entre alumnos |

## 1.4 Actores

| Actor | Descripción |
|---|---|
| Postulante | Estudia, practica, rinde exámenes, paga Premium, pregunta al tutor |
| Docente | Postulante o externo aprobado por la academia; publica clases, en vivos y aportes |
| Administrador | Dueño de la academia; maneja el panel |
| Sistemas externos | Firebase (Auth, Firestore, Storage, Functions, Hosting), Google Gemini, Culqi, Google Play, Gmail (SMTP) |

## 1.5 Requerimientos funcionales (resumen)

El detalle, con criterios de aceptación y la prueba que comprueba cada uno,
está en las especificaciones de [`specs/`](../../specs/README.md).

| Id | Requerimiento | Spec |
|---|---|---|
| RF-01 | Registro e inicio de sesión con correo o Google; recuperar contraseña; eliminar cuenta | 001 |
| RF-02 | Matrícula automática con prueba gratis; fecha de inicio con corte a las 6 a. m. y sin domingos | 002 |
| RF-03 | Plan diario con los temas publicados del día; pausa y retoma del plan | 002 |
| RF-04 | Cursos y temas con clase en video, separata, preguntas dentro del video y avance real visto | 003 |
| RF-05 | Prácticas por tema corregidas en el servidor, idempotentes | 004 |
| RF-06 | Estimación del dominio por habilidad (BKT) y «Mi Ruta» con recomendaciones | 005 |
| RF-07 | Exámenes pasados; examen semanal de un intento con tiempo; ranking e historial | 006 |
| RF-08 | Tutor con IA por tema, con límite diario según el plan | 007 |
| RF-09 | Premium por Culqi (web), Yape/Plin con revisión, Google Play (Android); cupones y becas | 008 |
| RF-10 | Solicitud de docente; clases por tema con corazones; en vivos con cuenta regresiva | 009 |
| RF-11 | Aportes estilo TikTok con subida moderada, Me gusta, Guardar, filtros y cuotas | 010 |
| RF-12 | Avisos, reportes de errores, recordatorios, seminarios, narraciones y Libro de Reclamaciones | 011 |
| RF-13 | Panel: resumen, analítica, estudiantes, pagos, versiones, contenido, exámenes, ranking, docentes, aportes, avisos, estado del sistema y configuración | 012 |

## 1.6 Requerimientos no funcionales

| Id | Categoría | Requerimiento | Cómo se cumple |
|---|---|---|---|
| RNF-01 | Seguridad | Las respuestas correctas nunca llegan al dispositivo | Colecciones `claves_*` cerradas; corrige Cloud Functions |
| RNF-02 | Seguridad | Todo lo no declarado está cerrado | `firestore.rules` + 34 pruebas de reglas con el emulador |
| RNF-03 | Seguridad | El alumno no cambia su plan, rol ni estado | Reglas de `usuarios` |
| RNF-04 | Seguridad | Secretos fuera del código | Secret Manager (`GEMINI_API_KEY`, `CULQI_LLAVE_SECRETA`, `CORREO_CLAVE_APP`) |
| RNF-05 | Integridad | Un intento de examen por semana aunque lleguen dos llamadas | `create()` con id fijo y transacción |
| RNF-06 | Auditoría | Toda acción del panel queda registrada | `registro_admin` en el mismo lote |
| RNF-07 | Disponibilidad | IA con modelo de respaldo ante saturación | `functions/src/tutor/proveedores/gemini.js` |
| RNF-08 | Rendimiento | Temario y publicados en una lectura cada uno | `curriculos/{version}`, `publicaciones_version/{version}` |
| RNF-09 | Costo | Límite de instancias y cuotas diarias | `maxInstances: 10`; cuotas de tutor y Aportes |
| RNF-10 | Usabilidad | Español claro, sin errores crudos; hora de Lima | Traductores de errores; servicios de fecha con America/Lima |
| RNF-11 | Portabilidad | Un solo código para Android y web | Flutter 3.47.7 |
| RNF-12 | Mantenibilidad | Dominio sin Firebase, probado sin emulador | Arquitectura por capas (cap. 3) |
| RNF-13 | Calidad | Cada push pasa formato, análisis y unas 620 pruebas | GitHub Actions (cap. 12) |
| RNF-14 | Legal | Términos, privacidad, devoluciones, eliminación de cuenta y Libro de Reclamaciones | Páginas en `hosting/` y función `registrarReclamo` |

## 1.7 Historias de usuario principales

| Id | Como… | quiero… | para… | Prioridad |
|---|---|---|---|---|
| HU-01 | postulante | entrar con mi cuenta de Google | empezar sin llenar formularios | P1 |
| HU-02 | postulante | ver qué temas me tocan hoy | no perder tiempo decidiendo | P1 |
| HU-03 | postulante | ver la clase dentro de la app | estudiar desde el celular | P1 |
| HU-04 | postulante | practicar y saber en qué fallé | mejorar | P1 |
| HU-05 | postulante | que la app me diga qué reforzar | estudiar lo que más necesito | P1 |
| HU-06 | postulante | dar un examen cada sábado y ver mi puesto | medirme como en la admisión | P1 |
| HU-07 | postulante | preguntar mis dudas a cualquier hora | no quedarme trabado | P1 |
| HU-08 | postulante | pagar con Yape o tarjeta | seguir después de la prueba | P1 |
| HU-09 | docente | publicar mis clases y en vivos | llegar a más postulantes | P2 |
| HU-10 | administrador | publicar el ciclo día por día | controlar el avance del contenido | P1 |
| HU-11 | administrador | aprobar pagos y docentes | evitar fraudes y contenido malo | P1 |
| HU-12 | administrador | ver si el sistema está sano | reaccionar antes que el alumno se queje | P2 |
