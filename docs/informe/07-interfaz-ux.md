# 7. Interfaz y experiencia de usuario

Sinchi tiene dos interfaces con usuarios distintos:

| Interfaz | Usuario | Dónde | Pensada para |
|---|---|---|---|
| App del alumno | Postulante a la UNSCH (15–19 años) | `https://sinchi-165c8.web.app/app/` y Android | Celular, una mano, ratos cortos |
| Panel de control | Administrador de la academia | `https://sinchi-165c8.web.app/admin/` | PC, pantalla ancha, revisar y aprobar |

Las capturas de este capítulo son de la app publicada (7 dic 2026), con la
ventana del navegador al ancho de un celular para la app del alumno. Los
correos y teléfonos se desenfocaron.

> **Capturas manuales vs. capturas E2E.** Este capítulo usa capturas de la
> app real con datos reales. Las pruebas E2E (cap. 6) también guardan
> capturas (`e2e1_1_bienvenida.png` … `e2e4_2_premium.png`, artefacto
> **capturas-e2e**), pero con datos falsos y en un Chrome sin pantalla: son
> evidencia de que el flujo funciona, no de cómo se ve la app en uso.

## 7.1 Principios de diseño

| Principio | Cómo se aplica | Dónde se ve |
|---|---|---|
| **Una sola cosa que hacer hoy** | El Inicio no muestra el temario entero sino «Tu ruta de hoy»: 3 temas elegidos por el BKT (spec 005) | 7.3 |
| **Retroalimentación al instante** | El quiz se corrige en el servidor y muestra la respuesta correcta y la explicación de cada pregunta | 7.4 |
| **El error no castiga** | «Vas por buen camino», «Para reforzar»; los temas débiles vuelven como práctica, no como nota roja | 7.4 |
| **Identidad propia** | Puma andino (Sinchi = «fuerte» en quechua), fondo oscuro con tarjetas de vidrio, constelación como avatar; el panel usa grafito y ámbar para no confundirse con la app | 7.2 |
| **Mobile first** | Barra inferior con 5 pestañas, botones al alcance del pulgar, sin tablas en la app del alumno | todo 7.2–7.5 |
| **El panel explica cada pantalla** | Cada sección del panel dice en una línea qué es y qué se espera del administrador | 7.6 |
| **Nada se borra sin querer** | Pagos «aprobados/rechazados», solicitudes «no aprobadas»: se cambia el estado, el registro queda | 7.6 |

## 7.2 Entrada: bienvenida, sesión y preparación del plan

| Bienvenida | Iniciar sesión | Preparando el plan |
|---|---|---|
| ![Bienvenida](capturas/app-01-bienvenida.webp) | ![Iniciar sesión](capturas/app-02-iniciar-sesion.webp) | ![Preparando](capturas/app-03-preparando-plan.webp) |
| Un mensaje y una acción («Desliza para empezar»); «¿Primera vez? Crear cuenta» abajo | Correo y contraseña, o «Continuar con Google» (un toque) | Mientras el servidor arma el plan (`prepararCuenta`), el puma animado evita una pantalla en blanco |

## 7.3 Inicio y cursos

| Inicio: tu ruta de hoy | Curso: temas de la semana | Perfil |
|---|---|---|
| ![Inicio](capturas/app-04-inicio-ruta-de-hoy.webp) | ![Curso](capturas/app-05-curso-temas.webp) | ![Perfil](capturas/app-15-perfil.webp) |
| 3 temas numerados, con curso y estado; abajo la semana y la fecha del examen | Cada tema con su número, día y estado («Disponible»); se publica según el calendario (spec 003) | Avatar de constelación, carrera, calendario de actividad del ciclo, Premium y guardados |

## 7.4 Aprender: clase, tutor, separata y quiz

| Tema: clase y quiz | Tutor con IA | Separata (PDF) |
|---|---|---|
| ![Tema](capturas/app-06-tema-clase.webp) | ![Tutor](capturas/app-07-tutor-ia.webp) | ![Separata](capturas/app-08-separata.webp) |
| Video de la clase arriba, quiz «Básico · corrección al instante» abajo; botón ＋ para más recursos | Responde sobre el material del tema (spec 007), con fórmulas en LaTeX | El material se abre en el visor del navegador, sin descargar nada |

| Pregunta | Resultado | Revisión |
|---|---|---|
| ![Pregunta](capturas/app-09-quiz-pregunta.webp) | ![Resultado](capturas/app-10-quiz-resultado.webp) | ![Revisión](capturas/app-11-quiz-revision.webp) |
| Una pregunta por pantalla, opciones grandes | «3 de 5 correctos» y un mensaje que dice qué repasar (con voz) | Cada pregunta con «Tu respuesta», «Respuesta correcta» y la explicación |

| Para reforzar | Aportes de docentes | Cuenta de docente |
|---|---|---|
| ![Reforzar](capturas/app-12-para-reforzar.webp) | ![Aportes](capturas/app-13-aportes.webp) | ![Docente](capturas/app-14-cuenta-docente.webp) |
| Tras el quiz, el tema con bajo dominio aparece en «Mi ruta» con su porcentaje | Videos cortos verticales de docentes aprobados (spec 010), con «me gusta» y guardar | Un docente aprobado envía clases y programa en vivos desde la misma app (spec 009) |

## 7.5 Recorrido del alumno

```mermaid
journey
  title Un día de estudio en Sinchi
  section Entrar
    Abre la app: 4: Alumno
    Inicia sesión con Google: 5: Alumno
  section Estudiar
    Ve «Tu ruta de hoy» (3 temas): 5: Alumno
    Mira la clase del tema: 4: Alumno
    Pregunta al tutor lo que no entendió: 5: Alumno
  section Practicar
    Resuelve el quiz: 3: Alumno
    Lee la corrección de cada pregunta: 4: Alumno
    El tema débil vuelve a su ruta: 4: Alumno, Sistema
  section Competir
    Rinde el examen semanal: 3: Alumno
    Ve su puesto en el ranking: 5: Alumno
```

## 7.6 Panel de control

| Resumen | Analítica |
|---|---|
| ![Resumen](capturas/panel-01-resumen.webp) | ![Analítica](capturas/panel-02-analitica.webp) |
| Matriculados, activos hoy, sin actividad, pagos por confirmar; actividad de 14 días | Estudiantes, Premium, ingresos de 6 meses y nuevos por mes |

| Estudiantes | Pagos |
|---|---|
| ![Estudiantes](capturas/panel-03-estudiantes.webp) | ![Pagos](capturas/panel-04-pagos.webp) |
| Filtros por estado y plan; avance del ciclo de cada alumno | Por revisar / aprobados / rechazados; ficha con método, N.° de operación y Premium hasta |

| Versiones y matrículas | Cursos y temas |
|---|---|
| ![Versiones](capturas/panel-05-versiones.webp) | ![Cursos](capturas/panel-06-cursos-temas.webp) |
| El ciclo como línea de estados (Preparación → Publicada → Activa → … → Archivada) | Temas por curso con su día, estado, video, separata, quiz y contenido |

| Exámenes pasados | Solicitudes de docentes |
|---|---|
| ![Exámenes](capturas/panel-07-examenes.webp) | ![Docentes](capturas/panel-08-docentes.webp) |
| Importar un examen en JSON y editar pregunta por pregunta | Revisar enlaces del docente, escribirle por WhatsApp, aprobar o retirar |

| Aportes | Estado del sistema | Configuración |
|---|---|---|
| ![Aportes](capturas/panel-09-aportes.webp) | ![Estado](capturas/panel-10-estado-sistema.webp) | ![Configuración](capturas/panel-11-configuracion.webp) |
| Encender el scroll para todos o un % de alumnos (lanzamiento gradual) | Firestore, Functions y Storage responden, con su latencia | Precio y días de Premium, datos de Yape/Plin; registro de acciones (quién hizo qué y cuándo) |

La configuración se guarda en Firestore y la app y las funciones la leen al
momento (las funciones la guardan 60 s en caché, cap. 11). Este es el camino
que se usa en la demostración en vivo del SDD (`docs/SDD.md`): cambiar un
valor en el panel y verlo en la app sin publicar una versión nueva.

## 7.7 Accesibilidad y detalles

- **Contraste:** texto claro sobre fondo casi negro. La acción principal de
  cada pantalla se distingue: botón blanco en la app («Empezar quiz»,
  «Hazte Premium») y ámbar en el panel («Matricular estudiante», «Guardar
  cambios»).
- **Tamaño de toque:** opciones del quiz y botones principales a todo el ancho, fáciles de tocar con el pulgar.
- **Lectores de pantalla:** 35 botones de ícono con `tooltip` y 13 widgets
  con `Semantics`, para que TalkBack lea qué hacen.
- **Voz:** el mensaje del resultado del quiz y las respuestas del tutor
  se pueden escuchar (`voz_puma.dart`, ícono de parlante).
- **Fórmulas:** LaTeX renderizado (`texto_con_latex.dart`) en preguntas,
  explicaciones, exámenes y tutor.
- **Sin pantallas en blanco:** animación del puma mientras carga; mensajes
  como «Todavía no enviaste ninguna» cuando una lista está vacía.
- **Errores en español:** «Correo o contraseña incorrectos», «No hay
  conexión. Revisa tu internet», en vez de los códigos de Firebase
  (`mensajes_autenticacion.dart` y su prueba).

## 7.8 Evidencia

| Qué | Dónde |
|---|---|
| Capturas de la app y el panel | `docs/informe/capturas/` (26) |
| Capturas de los flujos E2E | artefacto `capturas-e2e` del workflow **E2E** |
| Pruebas de pantallas | `test/**/presentation/`, `test/admin/` (cap. 5) |
| Historias de usuario de cada pantalla | sección 2 de `specs/001`–`012` |
