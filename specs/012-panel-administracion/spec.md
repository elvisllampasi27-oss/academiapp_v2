# Especificación: Panel de administración

- **Id:** `012-panel-administracion` · **Código:** `lib/admin/`, entrada `lib/main_admin.dart`, publicado en `/admin/`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `estadoSistema`, `eliminarCuentaAlumno`, `decidirAporte`

## 1. Contexto y problema

La academia la maneja una sola persona. Necesita, desde el navegador, cargar
contenido, publicar el ciclo día por día, aprobar pagos y docentes, ver
cómo van los alumnos y saber si el sistema está sano, sin tocar la consola
de Firebase.

## 2. Historias de usuario (rol: administrador)

| Id | Sección | Dado / Cuando / Entonces |
|---|---|---|
| CA-1 | Acceso | Solo entra quien tiene el permiso `admin` en su token |
| CA-2 | Resumen | Ve cifras y lo que requiere atención (pagos y reportes pendientes) |
| CA-3 | Analítica | Ingresos y registros por mes, carreras, situación y retención, sin guardar datos nuevos |
| CA-4 | Estudiantes | Lista, filtra sin tildes, abre la ficha con su avance; suspende con confirmación; detecta inactivos (5+ días) |
| CA-5 | Pagos y cupones | Aprueba un pago solo después de verificarlo; crea cupones y becas |
| CA-6 | Versiones | Crea una versión copiando el temario (y el material si se pide); ve el estado de cada día y qué falta publicar; el calendario pone 3 temas de lunes a viernes y 2 el sábado |
| CA-7 | Cursos y temas | Edita video, contenidos, narraciones y preguntas dentro del video; ve qué tan completo está cada tema |
| CA-8 | Exámenes | Importa JSON (formato V1 y de `tool/`), separa pregunta pública y clave, valida antes de guardar, sube imágenes por nombre; elimina siempre confirmando |
| CA-9 | Ranking | Tabla completa por examen publicado: más nota, menos tiempo, quién terminó antes |
| CA-10 | Docentes, clases, en vivos | Revisa el canal y aprueba o rechaza con motivo; retira cuentas; termina un en vivo |
| CA-11 | Aportes | Mira, aprueba o rechaza con motivo; oculta y reabre; enciende Aportes (solo admins / todos / porcentaje); ranking de docentes |
| CA-12 | Avisos y reportes | Publica, pausa y elimina avisos; la bandeja lleva a la pregunta y responde al resolver |
| CA-13 | Estado del sistema | Revisa Firestore, Functions y Storage con tiempos de respuesta; dice si hay clave de Gemini sin mostrarla |
| CA-14 | Configuración | Precio, días de Premium, límites del tutor, llave pública de Culqi, Yape/Plin |

## 3. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-012-1 | Auditoría | Cada cambio se escribe con su entrada en `registro_admin` en el mismo lote; el registro solo agrega, con el admin y la hora reales |
| RNF-012-2 | Seguridad | Las reglas exigen el permiso `admin` para escribir; el panel no usa claves de servicio |
| RNF-012-3 | Tiempo real | Bandeja, pagos, aportes y docentes se actualizan solos (`snapshots()`) |
| RNF-012-4 | Reutilización | El panel usa el mismo dominio que la app (calendario, BKT, inicio) |

## 4. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1 | `lib/admin/acceso/puerta_admin.dart` | `reglas/reglas.test.js` |
| CA-2, CA-4 | `lib/admin/resumen/`, `estudiantes/` | `test/admin/estudiantes_admin_test.dart`, `modelo_estudiantes_test.dart` |
| CA-3 | `lib/admin/analitica/` | `test/admin/analitica_test.dart` |
| CA-5 | `lib/admin/pagos/` | `test/admin/pagos_admin_test.dart` |
| CA-6 | `lib/admin/versiones/` | `test/admin/versiones_admin_test.dart` |
| CA-7 | `lib/admin/contenido/` | `test/admin/contenido_admin_test.dart`, `narraciones_admin_test.dart` |
| CA-8 | `lib/admin/examenes/`, `lib/admin/importar/` | `test/admin/examenes_admin_test.dart`, `importar_json_test.dart` |
| CA-9 | `lib/admin/ranking/` | `test/admin/ranking_admin_test.dart` |
| CA-10 | `lib/admin/docentes/` | `docentes_admin_test.dart`, `clases_docentes_admin_test.dart`, `en_vivos_admin_test.dart` |
| CA-11 | `lib/admin/aportes/` | `test/admin/aportes/aportes_admin_test.dart` |
| CA-12 | `lib/admin/avisos/`, `lib/admin/bandeja/` | `avisos_admin_test.dart`, `bandeja_admin_test.dart` |
| CA-13 | `lib/admin/sistema/`, `functions/src/sistema/estado.js` | `estado_sistema_test.dart`, `functions/test/estado.test.js` |
| RNF-012-1 | `lib/admin/registro_admin.dart`, `firestore.rules` | `reglas/reglas.test.js` («registro del panel…») |
