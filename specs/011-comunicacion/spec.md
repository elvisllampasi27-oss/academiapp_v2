# Especificación: Comunicación con el alumno

- **Id:** `011-comunicacion` · **Módulos:** `lib/features/avisos`, `reportes`, `recordatorios`, `seminars`, `narrations`; página `/libro-de-reclamaciones/`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `registrarReclamo`

## 1. Contexto y problema

La academia necesita avisar cosas (cambios, feriados), recordar al alumno
que estudie, recibir reportes de errores en preguntas o temas y, por ley
(Indecopi), atender reclamos con un Libro de Reclamaciones virtual.

## 2. Historias de usuario

### HU-1 · Avisos (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | el admin publica un aviso | abro Inicio | lo veo arriba, importantes primero; no veo vencidos ni de otra versión |
| CA-1.2 | — | toco la X | se oculta |

### HU-2 · Reportar un problema (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | estoy en un tema, una pregunta o Perfil | toco la bandera y escribo (5-1000 caracteres) | se crea el reporte «nuevo» con su contexto |
| CA-2.2 | el admin lo resuelve con una respuesta | abro «Mis reportes» | veo la respuesta |

### HU-3 · Recordatorios (P2, Android)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | plan andando | temprano | me recuerda los temas de hoy con sus nombres |
| CA-3.2 | ya hice los de hoy | — | no me recuerda lo que falta |
| CA-3.3 | plan en pausa | — | un solo aviso amable dos días después |
| CA-3.4 | falta una semana para el examen del sábado | — | entra el recordatorio del examen |

### HU-4 · Seminarios y narraciones (P3)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-4.1 | un seminario | pasa el tiempo | pasa de próximo a en vivo y a grabado; los grabados se ven en la app |
| CA-4.2 | un grabado | — | solo aparece en Inicio si es de un curso que le ayuda (sin importar tildes) |
| CA-4.3 | un tema con narraciones | las escucho | puedo pausar, cambiar velocidad y volver a empezar; al empezar otra, la anterior se pausa |

### HU-5 · Libro de Reclamaciones (P1, legal)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-5.1 | lleno la hoja | envío | recibe número correlativo (LR-AAAA-NNNNNN) y una constancia por correo |
| CA-5.2 | — | — | el plazo de respuesta es de 15 días hábiles desde el día siguiente |
| CA-5.3 | falla el correo | — | la hoja queda guardada igual |
| CA-5.4 | un robot o abuso | — | campo trampa y máximo 5 hojas por hora |

## 3. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-011-1 | Seguridad | El alumno solo lee avisos activos; crea su reporte como «nuevo»; nadie escribe reclamos desde la app y solo el admin los lee |
| RNF-011-2 | Auditoría | Los reportes nunca se borran |
| RNF-011-3 | Rendimiento | Sin red, las secciones de narraciones no ocupan lugar ni bloquean |

## 4. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, 1.2 | `lib/features/avisos/` | `test/features/avisos/aviso_test.dart`, `test/admin/avisos_admin_test.dart` |
| CA-2.1, 2.2 | `lib/features/reportes/`, `lib/admin/bandeja/` | `test/features/reportes/reporte_test.dart`, `test/admin/bandeja_admin_test.dart` |
| CA-3.1–3.4 | `lib/features/recordatorios/domain/recordatorios.dart` | `test/features/recordatorios/recordatorios_test.dart` |
| CA-4.1, 4.2 | `lib/features/seminars/` | `seminarios_test.dart`, `relevancia_seminario_test.dart` |
| CA-4.3, RNF-011-3 | `lib/features/narrations/` | `narracion_test.dart`, `seccion_narraciones_test.dart` |
| CA-5.1–5.4 | `functions/src/reclamos/registrar_reclamo.js`, `hosting/libro-de-reclamaciones/` | `functions/test/registrar_reclamo.test.js` |
| RNF-011-1 | `firestore.rules` | `reglas/reglas.test.js` («avisos…», «reportes…», «libro de reclamaciones…») |
