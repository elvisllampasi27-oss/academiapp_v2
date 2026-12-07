# Especificación: Aportes (micro-aprendizaje estilo TikTok)

- **Id:** `010-aportes` · **Módulo:** `lib/features/aportes`, `lib/admin/aportes`
- **Estado:** retroactiva (6 dic 2026). Decisiones en `docs/adr/0001-aportes.md`; piloto en `docs/PILOTO_APORTES.md`
- **Funciones:** `pedirSubidaAporte`, `confirmarSubidaAporte`, `decidirAporte`, `marcarAporte`, `pedirTemaAporte`, `prepararDescargaAporte`, `limpiarSubidasAportes` (cada hora)

## 1. Contexto y problema

Los alumnos quieren repasar rápido desde el celular, deslizando como en
TikTok, y los docentes casi no preparan material gratis. Aportes es un
**experimento** que se puede apagar con un interruptor sin tocar el resto.

## 2. Historias de usuario

### HU-1 · Subir un aporte (docente) (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | Aportes está apagado | abro Subir | avisa y no deja subir |
| CA-1.2 | soy docente aprobado y Aportes está encendido | subo un video (≤3 min, ≤300 MB), un PDF (≤5 MB) o fotos (≤10, ≤1 MB c/u) a un tema u «Otros» | queda «subiendo» y, al confirmar el archivo, «pendiente» |
| CA-1.3 | el archivo no cumple tipo, peso o duración | — | el servidor lo rechaza con su motivo |
| CA-1.4 | subo el mismo archivo con otro id | — | se detecta como duplicado (huella SHA-256) |
| CA-1.5 | pasé mi cuota (3 al día, 5 pendientes, 60 s de espera) o el tope global | — | no me deja |
| CA-1.6 | reintento el mismo aporte | — | no gasto otra cuota |
| CA-1.7 | — | abro «Mis aportes» | veo estado y motivo |

### HU-2 · Revisar (admin) (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | un aporte pendiente | lo miro y apruebo | se publica, se libera el pendiente y se anota en el registro |
| CA-2.2 | — | lo rechazo | pide motivo y lo ve el docente |
| CA-2.3 | — | — | puedo ocultar un publicado y reabrir un rechazado |
| CA-2.4 | 7 rechazos de los últimos 10 | — | el docente queda con bandera |
| CA-2.5 | se publican fotos | — | se arma `descarga.pdf` con marca de agua |

### HU-3 · Ver aportes (alumno) (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | Aportes visible para mí | abro el scroll | veo el primer aporte con la marca «Sinchi · docente» |
| CA-3.2 | — | doy Me gusta / Guardar | cuenta una vez por alumno; lo guardado sale en «Mis guardados» |
| CA-3.3 | vi 40 en el día | sigo deslizando | se detiene (tope diario) |
| CA-3.4 | — | «No me interesa» / Reportar | queda guardado / pasa al siguiente |
| CA-3.5 | — | filtro por tipo, curso o tema | solo veo eso |
| CA-3.6 | el tema no tiene aportes | — | puedo pedirlo (cuenta una vez por alumno) |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-010-1 | Leer `config/funciones` (activo, soloAdmin, porcentaje, topes) y negarse si está apagado |
| RF-010-2 | Decidir quién ve Aportes por interruptores y una cubeta estable 0-99 igual en app y servidor |
| RF-010-3 | Dar una ruta de subida por archivo dentro de la carpeta del docente, con vigencia de 1 hora |
| RF-010-4 | Descartar cada hora las subidas vencidas y liberar su lugar |
| RF-010-5 | Usar el día de Lima para las cuotas |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-010-1 | Fallar cerrado | Sin documento de configuración o con basura: apagado y solo admin |
| RNF-010-2 | Rendimiento | La configuración se cachea 60 s por instancia de función |
| RNF-010-3 | Seguridad | La app solo lee; Me gusta, guardados y pedidos solo los escribe el servidor |
| RNF-010-4 | Costo | Topes diarios por docente y global |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, 1.7, RF-010-1/2 | `domain/configuracion_aportes.dart`, `presentation/subir_aporte_page.dart` | `test/features/aportes/configuracion_aportes_test.dart`, `subir_aporte_page_test.dart` |
| CA-1.2–1.6, RF-010-3/5 | `domain/subida_aporte.dart`, `functions/src/aportes/subida.js` | `test/features/aportes/subida_aporte_test.dart`, `functions/test/aportes_subida.test.js` |
| CA-2.1–2.4 | `lib/admin/aportes/`, `functions/src/aportes/decision.js` | `test/admin/aportes/aportes_admin_test.dart`, `functions/test/aportes_decision.test.js` |
| CA-2.5 | `functions/src/aportes/marca_agua.js` | `functions/test/aportes_marca_agua.test.js` |
| CA-3.1–3.6 | `presentation/scroll_aportes_page.dart`, `domain/aporte.dart`, `functions/src/aportes/interaccion.js` | `test/features/aportes/scroll_aportes_page_test.dart`, `aporte_test.dart`, `functions/test/aportes_interaccion.test.js` |
| RF-010-4 | `functions/src/aportes/limpieza.js` | `functions/test/aportes_limpieza.test.js` |
| RNF-010-1/2 | `functions/src/aportes/configuracion.js` | `functions/test/aportes_configuracion.test.js` |
| RNF-010-3 | `firestore.rules` | `reglas/reglas.test.js` («aportes: …») |
