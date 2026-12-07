# Especificación: Modelo del alumno (BKT) y ruta personalizada

- **Id:** `005-modelo-alumno-ruta` · **Módulos:** `lib/features/student_model`, `lib/features/adaptive_engine`
- **Estado:** retroactiva (6 dic 2026)

## 1. Contexto y problema

No todos los postulantes fallan en lo mismo. Con lo que responden en las
prácticas, el sistema estima cuánto domina cada habilidad y le recomienda
qué reforzar, practicar o profundizar, en lugar de un plan igual para todos.

Se usa **Bayesian Knowledge Tracing (BKT)** con parámetros iniciales
provisionales: conocimiento inicial 0,20; aprendizaje 0,10; adivinanza 0,25;
desliz 0,10.

## 2. Historias de usuario

### HU-1 · Estimar el dominio (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | no hay evidencias | se calcula el dominio | queda el conocimiento inicial |
| CA-1.2 | una respuesta correcta | se actualiza | la estimación sube |
| CA-1.3 | después de responder | — | se aplica la probabilidad de aprendizaje |
| CA-1.4 | varias evidencias | — | se procesan en orden cronológico |
| CA-1.5 | parámetros fuera de [0, 1] | se crean | se rechazan |

### HU-2 · Mi Ruta (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | dominio < 0,50 | se recomienda | «reforzar» (prioridad 3) |
| CA-2.2 | 0,50 ≤ dominio < 0,80 | — | «practicar» (prioridad 2) |
| CA-2.3 | dominio ≥ 0,80 | — | «profundizar» (prioridad 1) |
| CA-2.4 | varias habilidades | abro Mi Ruta | se agrupan por tipo, ordenadas por prioridad, con su dominio, y abren el tema |
| CA-2.5 | sin evidencias | abro Mi Ruta | explica qué hacer (ruta vacía) |

### HU-3 · Mapa de actividad (P3)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | practiqué varios días | veo mi perfil | un mapa de cuadritos con la intensidad por día y la racha |
| CA-3.2 | hoy todavía no practiqué | — | la racha no se rompe |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-005-1 | Actualizar P(conocimiento) con la fórmula de BKT ante cada respuesta |
| RF-005-2 | Clasificar el dominio en bajo/medio/alto con umbrales 0,50 y 0,80 |
| RF-005-3 | Generar una recomendación por habilidad y ordenarlas por prioridad |
| RF-005-4 | Contar preguntas por día y franja de 3 horas, solo dentro de la matrícula |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-005-1 | Mantenibilidad | El modelo es Dart puro, sin Firebase, y guarda `modeloVersion` para poder recalibrar |
| RNF-005-2 | Integridad | Las evidencias solo las escribe el servidor |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, CA-1.4 | `student_model/domain/services/calcular_estado_dominio_service.dart` | `calcular_estado_dominio_service_test.dart` |
| CA-1.2, CA-1.3, RF-005-1 | `student_model/domain/services/modelo_bkt_service.dart` | `modelo_bkt_service_test.dart` |
| CA-1.5 | `student_model/domain/entities/parametros_bkt.dart` | `parametros_bkt_test.dart` |
| CA-2.1–2.3, RF-005-3 | `adaptive_engine/domain/services/adaptive_engine_service.dart` | `adaptive_engine_service_test.dart` |
| CA-2.4, CA-2.5 | `adaptive_engine/presentation/pages/mi_ruta_page.dart`, `construir_mi_ruta_service.dart` | `mi_ruta_page_test.dart`, `construir_mi_ruta_service_test.dart` |
| CA-3.1, 3.2, RF-005-4 | `student_model/domain/entities/actividad_alumno.dart`, `presentation/mapa_actividad.dart` | `actividad_alumno_test.dart`, `mapa_actividad_test.dart` |
