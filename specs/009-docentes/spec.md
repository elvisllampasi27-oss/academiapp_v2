# Especificación: Docentes, clases y en vivos

- **Id:** `009-docentes` · **Módulo:** `lib/features/teachers`, `lib/admin/docentes`
- **Estado:** retroactiva (6 dic 2026)

## 1. Contexto y problema

Ayacucho tiene docentes de academia con canales de YouTube y TikTok. Sinchi
les da un lugar para llegar a los postulantes (clases por tema y en vivos)
y la academia revisa todo antes de publicarlo.

## 2. Historias de usuario

### HU-1 · Pedir cuenta de docente (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | cualquier usuario | envía celular y enlaces de su canal | la solicitud queda «en revisión» |
| CA-1.2 | pega el texto que copia TikTok | — | la app saca los enlaces |
| CA-1.3 | el admin no la aprueba | — | el usuario ve el motivo y la corrige |
| CA-1.4 | el admin la aprueba | — | puede enviar clases y programar en vivos (no recibe Premium ni matrícula) |
| CA-1.5 | el admin retira la cuenta | — | se ocultan sus clases y en vivos |

### HU-2 · Clases de YouTube por tema (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | soy docente aprobado | elijo curso, tema y envío el video | queda pendiente hasta que el admin la publique |
| CA-2.2 | soy alumno en un tema | veo las clases | primero las más queridas; a igual cantidad, la más nueva |
| CA-2.3 | doy corazón | — | cambia al instante; si falla, vuelve; uno por alumno |
| CA-2.4 | el tema no tiene clases | — | la sección no ocupa lugar |

### HU-3 · En vivos (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | soy docente | programo TikTok, Meet o YouTube con horario | queda por revisar |
| CA-3.2 | soy alumno | abro Inicio | veo cuenta regresiva; puedo unirme 10 min antes; en vivo primero, luego el más cercano; los terminados desaparecen |
| CA-3.3 | — | abro la página del docente | veo sus redes, en vivos y clases |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-009-1 | Guardar la solicitud privada (`solicitudes_docente/{uid}`) y lo público aparte (`docentes/{uid}`, sin celular) |
| RF-009-2 | Mantener el contador de corazones ±1 junto con el corazón propio en un lote |
| RF-009-3 | Calcular el estado del en vivo: próximo, en vivo, terminado |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-009-1 | Seguridad | Solo un docente aprobado envía clases o en vivos; el alumno ve solo lo aprobado |
| RNF-009-2 | Privacidad | El celular del docente solo lo ven él y el admin |
| RNF-009-3 | Moderación | Todo pasa por el panel antes de llegar al alumno |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1–1.3 | `domain/solicitud_docente.dart`, `presentation/solicitud_docente_page.dart` | `test/features/teachers/solicitud_docente_test.dart` |
| CA-1.4, 1.5 | `lib/admin/docentes/docentes_page.dart` | `test/admin/docentes_admin_test.dart` |
| CA-2.1–2.4, RF-009-2 | `domain/clase_docente.dart`, `presentation/seccion_clases_docentes.dart`, `corazones_clases.dart` | `test/features/teachers/clases_docente_test.dart`, `test/admin/clases_docentes_admin_test.dart` |
| CA-3.1–3.3, RF-009-3 | `domain/en_vivo.dart`, `presentation/en_vivos.dart`, `perfil_docente_page.dart` | `test/features/teachers/en_vivos_test.dart`, `test/admin/en_vivos_admin_test.dart` |
| RNF-009-1/2 | `firestore.rules` | `reglas/reglas.test.js` («docentes…», «clases de docentes…», «en vivos…») |
