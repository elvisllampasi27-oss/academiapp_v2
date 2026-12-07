# Especificación: Temario, cursos y clases por tema

- **Id:** `003-temario-clases` · **Módulo:** `lib/features/academic`
- **Estado:** retroactiva (6 dic 2026)

## 1. Contexto y problema

El postulante necesita saber qué estudiar y estudiarlo dentro de la app:
un video corto, una separata y preguntas que lo mantengan atento. La
academia necesita saber si de verdad vio la clase (no solo si la abrió).

## 2. Historias de usuario

### HU-1 · Explorar cursos y temas (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | la versión tiene 6 áreas, 17 cursos y 205 temas | abro Cursos | veo los cursos con sus temas publicados |
| CA-1.2 | — | filtro por área | solo veo los cursos de esa área |
| CA-1.3 | un tema no publicado | lo toco | no se abre |

### HU-2 · Ver la clase de un tema (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | el tema tiene video | lo abro | la clase se ve dentro de la app y se registra lo visto |
| CA-2.2 | ya vi una parte | vuelvo | continúa donde me quedé |
| CA-2.3 | veo de corrido | llego al 90 % | la clase queda completa |
| CA-2.4 | adelanto el video | — | lo saltado no suma; si luego lo veo, sí |
| CA-2.5 | repito una parte | — | no cuenta dos veces |
| CA-2.6 | hay una pregunta en el segundo 120 | paso por ese segundo viendo (no saltando) | la clase se pausa, respondo y sigue |
| CA-2.7 | toco + | — | se abren la separata y las dudas, pausando la clase |
| CA-2.8 | el tema no tiene material | lo abro | dice que se está preparando |
| CA-2.9 | falla la carga o el enlace es inválido | — | puedo reintentar / veo un aviso sin que falle la app |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-003-1 | Leer el temario de la versión del alumno en un documento y convertirlo en entidades |
| RF-003-2 | Mostrar el material del tema ordenado (contenidos por orden; recursos por tipo y título), solo de la versión del alumno y respetando reemplazos |
| RF-003-3 | Registrar los tramos vistos del video y calcular el avance real |
| RF-003-4 | Mostrar preguntas dentro del video en su segundo (formato mm:ss como YouTube) |
| RF-003-5 | Aceptar solo enlaces https; reconocer los formatos de YouTube y los ids de la V1 |
| RF-003-6 | Mostrar fórmulas LaTeX en línea y en bloque sin desbordar |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-003-1 | Seguridad | `progreso_clases`: cada alumno solo el suyo, con id `{uid}__{version}__{tema}` |
| RNF-003-2 | Rendimiento | Temario y publicados en 1 lectura cada uno |
| RNF-003-3 | Usabilidad | Las figuras no pasan del 40 % del alto y se amplían al tocarlas |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1–1.3 | `presentation/pages/cursos_page.dart` | `test/features/academic/presentation/cursos_page_test.dart` |
| RF-003-1 | `infrastructure/repositories/repositorio_curriculo_firestore.dart` | `curriculo_desde_mapa_test.dart`, `test/tool/curriculo_v1_test.dart` |
| CA-2.1, 2.2, 2.6–2.9 | `presentation/pages/tema_page.dart` | `test/features/academic/presentation/tema_page_test.dart` |
| CA-2.3–2.5, RF-003-3 | `domain/services/seguimiento_clase.dart` | `seguimiento_clase_test.dart` |
| RF-003-2 | `domain/services/obtener_material_tema_service.dart` | `obtener_material_tema_service_test.dart` |
| RF-003-4 | `domain/entities/pregunta_video.dart` | `pregunta_video_test.dart` |
| RF-003-5 | `presentation/utils/enlace_recurso.dart` | `enlace_recurso_test.dart` |
| RF-003-6, RNF-003-3 | `lib/core/` (texto con LaTeX, imagen figura) | `test/core/texto_con_latex_test.dart`, `imagen_figura_test.dart` |
| RNF-003-1 | `firestore.rules` | `reglas/reglas.test.js` («progreso de la clase…») |
