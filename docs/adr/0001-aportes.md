# ADR 0001: Aportes (micro-aprendizaje de docentes)

- Estado: aceptado para la fase 0 (3 dic 2026). Se revisa al cerrar cada fase.
- Vista previa acordada: lienzo «Sinchi Aportes, vista previa» (scroll,
  filtro, subir, alumno y panel).

## Contexto

Los alumnos quieren repasar rápido desde el celular, al estilo TikTok, y los
docentes casi no preparan material gratis. Aportes es un **experimento**: si
no funciona, se apaga con un interruptor y se retira sin tocar el resto de la
app.

## Decisiones

**Qué se sube.** Solo docentes aprobados (`docentes/{uid}`) y el admin. Los
alumnos no suben. Cada aporte es de un solo tipo:

| Tipo  | Límite inicial                  | Dónde vive                        |
| ----- | ------------------------------- | --------------------------------- |
| Video | 3 min y 300 MB (grabar a 720p)  | Bunny Stream (HLS, URL firmada)   |
| PDF   | 5 MB                            | Firebase Storage (ruta privada)   |
| Fotos | hasta 10, de 1 MB cada una      | Firebase Storage (ruta privada)   |

Cada aporte va a un tema del temario o a **Otros** (Repaso general,
Ejercicios, Técnicas de estudio, Admisión UNSCH). La lista de Otros vive en
configuración.

**Duración.** 3 minutos se comprueban tres veces: la cámara corta sola, la app
mide el archivo de la galería antes de subir (`image_picker` ignora
`maxDuration` en la galería) y el servidor vuelve a medir con lo que informa
Bunny. El cliente nunca es la última palabra.

**Revisión.** Humana, en un tablero de tres columnas del panel (Por revisar,
Aprobados, Rechazados). El sistema solo revisa lo medible: duración, peso y
repetidos (huella SHA-256). **Sin IA** en la v1.

**Estados.** `subiendo → procesando → pendiente → aprobada | rechazada`;
`aprobada → oculta` (admin, docente o 3 reportes); `oculta → aprobada` (admin);
`rechazada → pendiente` (admin reabre); `descartada` es final (subida vencida
o falla de Bunny). Toda transición la valida una función; las reglas no dejan
escribir estos documentos desde la app.

**Lo que ve el alumno.** Un solo scroll vertical que mezcla video, PDF y fotos
(PDF y fotos se pasan de lado), con filtro por tipo, curso, tema u Otros.
Botones: Me gusta, Guardar, Descargar y «⋯» (Reportar y No me interesa este
docente). Tema vacío o fin del scroll: «Pedir este tema» y, para docentes,
«Anímate a subir el primero». Tope diario de vistas.

**Descargas.** Se permiten, con marca de agua «Sinchi · docente» en video
(opción de la biblioteca de Bunny), PDF y fotos. Sin DRM: se acepta que alguien
grabe la pantalla. Cada descarga de video cuesta como una vista completa.

**Perfil.** Pasa a un panel lateral derecho (Drawer) que se abre con el avatar
de Inicio; su pestaña la ocupa Aportes. Mientras Aportes esté apagado, la
pestaña Perfil sigue igual.

**Interruptores** en `config/funciones` (los lee cualquier sesión, solo el
admin escribe): `activo`, `soloAdmin`, `porcentaje` y los límites. Por defecto
todo apagado. El porcentaje usa una cubeta estable por uid (FNV-1a, la misma en
la app y en las funciones). Las funciones guardan una copia 60 s.

**Costos.** Presupuesto de USD 20 al mes con avisos al 50, 80 y 100 %. Al 80 %
bajan los topes; al 100 % se pasa a `soloAdmin`. Nunca se borra para ahorrar.

**Incentivo.** Un tercio de beca para docentes con aportes aprobados. La meta
está por definir; el panel ya muestra el conteo por docente.

## Colecciones nuevas

`aportes` (lo público y lo del docente), `aportes_privado` (solo servidor),
`aportes_docente/{uid}` (cuotas y reputación), `aportes_global/{dia}`,
`aportes_hash/{hash}`, `aportes_marcas/{uid}_{aporteId}` (me gusta y
guardado), `aportes_pedidos` y `aportes_pedidos_alumnos` (un pedido por
alumno y tema) y `aportes_vistas/{uid}` (tope diario). Todo se declara en
`firestore.rules` con escritura cerrada: me gusta, guardar y pedir van por
las funciones `marcarAporte` y `pedirTemaAporte` (así nadie infla los
contadores); solo `aportes_vistas` la escribe la app, porque es un límite
para el propio alumno. Se prueba en `reglas/reglas.test.js`.

**Parte 5a (sin Bunny).** El video se reproduce desde Storage con
`video_player`; las fotos, en la app.

**Parte 5b.** Al publicar un PDF o unas fotos, la función
`prepararDescargaAporte` (con `pdf-lib`) arma `descarga.pdf` junto a los
originales: el PDF página por página o una página por foto (JPG o PNG), con
«Sinchi - <docente>» en diagonal y abajo. «Descargar» y «Abrir PDF» usan
siempre esa copia, nunca el original. Si falla, queda `descargaError` y el
panel lo muestra. «No me interesa este docente» se guarda en
`aportes_ocultos/{uid}` (lo escribe la app). Los docentes ven los temas más
pedidos al subir. El visor de PDF dentro de la app queda fuera por ahora
(sumaría un paquete nativo).

## Descartado

- Revisión con IA (el admin revisa a mano; el tope global es de 15 al día).
- Velocidad 1.5x o 2x.
- Pegar enlaces de YouTube o TikTok (no es profesional).
- Comentarios, mensajes y seguidores.
- Subidas de alumnos (moderación con menores).
- Descarga sin conexión con DRM, iOS y la web del alumno en la v1.

## Consecuencias

- Hace falta Blaze (funciones y Storage) y una cuenta de Bunny antes de la
  fase 1.
- Retirar Aportes: `activo` en falso, borrar los videos en Bunny, borrar las
  colecciones de arriba y las carpetas `lib/features/aportes/`,
  `lib/admin/aportes/` y `functions/src/aportes/`.

## Por verificar

- Peso real de los videos de los celulares de los docentes y si 300 MB alcanza.
- Si «No me interesa este docente» cuenta como bloqueo para Google Play.
- Esquema exacto de la firma de Bunny para HLS y para la subida (tus).
