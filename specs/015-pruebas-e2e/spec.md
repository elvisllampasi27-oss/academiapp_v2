# Especificación: Pruebas de punta a punta (E2E)

- **Id:** `015-pruebas-e2e` · **Rama:** `feat/015-pruebas-e2e`
- **Estado:** aprobada (SDD: escrita antes del código, 6 dic 2026; aclarada al planificar, ver §6)
- **Pedido original:** «Probar los flujos completos como los usaría un alumno, no solo piezas sueltas.»

## 1. Contexto y problema

Hay unas 620 pruebas unitarias, de widgets, de funciones y de reglas, pero
ninguna recorre la app entera arrancando desde `main`: bienvenida → cuenta →
plan → clase → práctica. Un error en cómo se unen las piezas (navegación,
dependencias) no lo detecta ninguna prueba actual.

## 2. Historias de usuario (flujos a cubrir)

| Id | Flujo | Dado | Cuando | Entonces |
|---|---|---|---|---|
| E2E-1 | Registro y primer día | un postulante nuevo | abre la app, crea su cuenta (con carrera) y se prepara su plan | ve «¡Bienvenido a Sinchi, Ana!», toca Empezar y llega al Inicio con «Tu ruta de hoy» |
| E2E-2 | Clase y práctica | un alumno con plan y sin prácticas | entra por Cursos a un tema, abre su quiz, responde y envía | ve «1 de 2 correctas» corregido por el servidor, y al volver el Inicio ya no le pide practicar (su ruta BKT tiene datos) |
| E2E-3 | Examen semanal | un alumno con el examen de su semana 1 abierto | abre Exámenes, confirma el único intento, responde y termina | ve su nota y su puesto en el ranking; el servidor recibió un solo envío |
| E2E-4 | Plan en pausa y Premium | un alumno cuya prueba terminó | abre Inicio y va a Premium | ve el plan en pausa y la opción de pago |
| E2E-5 | Panel | un administrador | entra al panel, publica un aviso | el aviso queda listado como activo · **siguiente iteración** (ver §6) |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-015-1 | Usar `integration_test` de Flutter arrancando la app real (`AcademiApp` / `AppAdmin`) con `Dependencias` de prueba en lugar de `Dependencias.firebase()` |
| RF-015-2 | No tocar producción: datos falsos en memoria (como las pruebas de widgets) |
| RF-015-3 | Correr en el CI en cada pull request, en Chrome (la plataforma que usan los alumnos en `/app/`) |
| RF-015-4 | Poder correrse también en el celular Android desde la PC |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-015-1 | Rapidez | Toda la suite E2E en menos de 5 minutos en el CI |
| RNF-015-2 | Estabilidad | Sin esperas fijas (`sleep`); se espera a que aparezca lo que se busca |
| RNF-015-3 | Evidencia | Capturas de pantalla de cada flujo para el informe |

## 5. Fuera de alcance

- Pagos reales con Culqi o Google Play (se prueban en sus módulos con fakes).
- E2E contra Firebase real o emuladores (posible mejora).

## 6. Aclaraciones al planificar (6 dic 2026)

Cambios hechos **en la especificación antes del código**, como pide la constitución (art. I):

1. **Plataforma del CI: Chrome en vez de Linux de escritorio.** Los alumnos usan
   la app web; Linux exigiría compilar complementos nativos (audio con
   GStreamer) que nadie usa en producción. En Chrome además se pueden guardar
   capturas de pantalla como evidencia (RNF-015-3).
2. **E2E-2 sin video.** Un video de YouTube dentro de la prueba depende de la
   red y no es determinista; el seguimiento del video ya lo cubren
   `seguimiento_clase_test.dart` y `tema_page_test.dart`. El flujo usa un tema
   sin video (cuenta como clase vista) y comprueba lo que sí une a todas las
   piezas: práctica → corrección → evidencias → BKT → Inicio.
3. **E2E-3 sin el «no puede darlo otra vez» en pantalla.** Ese caso ya lo
   prueban `ranking_semanal_test.dart` (pantalla) y `examenes.test.js`
   (servidor, `create()` con id fijo). Aquí se comprueba que el servidor falso
   recibió **un** envío.
4. **E2E-5 (panel) pasa a la siguiente iteración.** El panel tiene su propio
   contenedor de dependencias; se hará en una spec propia para no retrasar
   los flujos del alumno.
5. **Fecha real.** La app usa `DateTime.now()`; los datos falsos se arman
   respecto a hoy (lunes de esta semana, prueba que venció hace 7 días…) para
   que las pruebas pasen cualquier día, domingo incluido.
