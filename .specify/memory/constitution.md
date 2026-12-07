# Constitución de Sinchi

Versión 1.0.0 · ratificada el 6 de diciembre de 2026.

Son las reglas que **toda** funcionalidad debe cumplir. Cada `plan.md`
tiene una sección «Revisión contra la constitución» que las recorre una por
una. Si una funcionalidad necesita romper una regla, primero se cambia esta
constitución (con su versión) y se explica por qué.

Las reglas salen de cómo se construyó el producto; el detalle técnico está
en `docs/ARQUITECTURA.md` y `docs/ESTADO.md`.

## I. La especificación manda

Ninguna funcionalidad nueva empieza por el código. El orden es
`spec.md` (qué y por qué) → `plan.md` (cómo) → `tasks.md` (pasos) →
pruebas → código. Cada requisito tiene un id (`RF-NNN-x`) y cada criterio de
aceptación nombra la prueba que lo comprueba. Si el código cambia el
comportamiento, primero cambia la especificación.

## II. El dominio no conoce a Firebase

`lib/features/<módulo>/domain/` es Dart puro: no importa Flutter ni
Firebase. Las reglas del negocio (calendario, BKT, pausa del plan, cupones)
viven ahí y se prueban sin emulador. `infrastructure/` implementa las
interfaces y `presentation/` recibe las interfaces por constructor. Las
implementaciones reales se eligen en un solo lugar: `lib/app/dependencias.dart`.

## III. Lo que decide plata o notas lo decide el servidor

Corregir prácticas y exámenes, dar Premium, cobrar, matricular, contar
cuotas y hablar con la IA se hace en Cloud Functions. Las respuestas
correctas nunca viajan al celular antes de responder (`claves_*` con lectura
cerrada).

## IV. Las reglas niegan todo lo no declarado

Cada colección nueva se declara en `firestore.rules` (o `storage.rules`) y se
prueba en `reglas/reglas.test.js`. El estudiante no puede cambiar su plan,
rol ni estado. Administrador = permiso `admin` en el token.

## V. Toda funcionalidad llega con pruebas, y el CI debe quedar verde

- Dominio: pruebas unitarias.
- Pantallas: pruebas de widgets con datos falsos.
- Funciones: pruebas con `node --test`.
- Reglas: pruebas con el emulador.
- Flujos completos: pruebas de punta a punta (`integration_test/`).

El CI (`.github/workflows/ci.yml`) corre formato, análisis y todas las
pruebas en cada pull request. No se fusiona en rojo.

## VI. Fallar cerrado y poder apagar

Si falta una configuración o llega con basura, la función queda apagada,
no abierta (ej.: Aportes). Las funcionalidades experimentales tienen un
interruptor en el panel (`config/...`) y se pueden retirar sin tocar el resto.

## VII. Cada acción del panel deja rastro

Todo cambio hecho desde el panel se escribe junto con su entrada en
`registro_admin`, en el mismo lote. Pagos, matrículas y reportes no se
borran: cambian de estado.

## VIII. Pensado para el postulante de Ayacucho

- Español claro, sin tecnicismos ni mensajes de error crudos.
- Funciona en celulares de gama baja y con datos móviles: cargas cortas,
  imágenes en WebP, nada pesado al abrir.
- Hora de Lima para todo lo que dependa del día (plan, exámenes, cuotas).
- Accesible: respeta «reducir animaciones» del sistema y lee en voz alta
  (tutor, resultados) para quien prefiera escuchar.

## IX. Simple antes que ingenioso

Sin contenedor de inyección, sin `go_router`, sin Bloc ni Riverpod mientras
el constructor y `setState` alcancen. Un módulo no importa la
`presentation` de otro. Se reconsidera solo cuando una pantalla necesite
compartir estado vivo con otra, y se anota como ADR en `docs/adr/`.

## X. Costos bajo control

Las funciones tienen `maxInstances` (10 por defecto). Las cuotas por día
(tutor, aportes) protegen el presupuesto. Las lecturas se agrupan en un
documento cuando se puede (`curriculos/{version}`,
`publicaciones_version/{version}`) y lo estático va por Hosting con caché.
