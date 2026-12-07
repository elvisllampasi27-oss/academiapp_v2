# Especificación: Matrícula, prueba gratis y plan diario

- **Id:** `002-matricula-plan` · **Módulos:** `lib/features/enrollment`, `lib/app/inicio`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `prepararCuenta`

## 1. Contexto y problema

Un postulante que se registra un jueves en la noche no debe "perder" días ni
empezar un domingo. La academia trabaja por **versiones académicas** (ciclo
2027-I: 17 cursos, 205 temas, 73 días) y cada alumno avanza por su propio
calendario a partir de su fecha de inicio. Antes de pagar, prueba todo gratis.

## 2. Historias de usuario

### HU-1 · Matrícula automática con prueba gratis (P1)

Como **postulante nuevo** quiero quedar matriculado al terminar mi registro
para empezar sin trámites.

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | me registro antes de las 6 a. m. (Lima) | se prepara mi cuenta | empiezo ese mismo día |
| CA-1.2 | me registro después de las 6 a. m. | — | empiezo al día siguiente |
| CA-1.3 | el día que toca es domingo | — | empiezo el lunes |
| CA-1.4 | la versión aún no abre | — | mi inicio espera a la apertura |
| CA-1.5 | soy nuevo | — | recibo prueba gratis con todo incluido hasta el lunes después de mi primer examen semanal |
| CA-1.6 | ya tengo matrícula activa, o una suspendida por el admin | — | no se crea otra |
| CA-1.7 | no hay versiones abiertas | — | me dice que las matrículas están cerradas |
| CA-1.8 | falla la preparación | — | veo el motivo y puedo reintentar |

### HU-2 · Ver el plan del día (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | estoy en mi día N | abro Inicio | veo saludo, temas del día publicados y lo ya practicado |
| CA-2.2 | aún no llega mi día 1 | abro Inicio | dice cuándo empiezo |
| CA-2.3 | es domingo | — | no hay temas |
| CA-2.4 | — | veo la barra de la semana | muestra temas hechos y el examen del sábado |
| CA-2.5 | un tema no está publicado | — | no aparece en el día |

### HU-3 · Pausa del plan (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | terminó mi prueba o mi Premium | abro Inicio | el plan está en pausa, dice en qué semana me quedé y ofrece Premium |
| CA-3.2 | pago el mismo lunes en que acabó la prueba | — | sigo igual |
| CA-3.3 | pago días después | — | retomo el lunes siguiente, en la semana donde me quedé |
| CA-3.4 | mi Premium acabó a mitad de semana | pago | retomo desde el lunes de esa semana |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-002-1 | Calcular la fecha de inicio con corte a las 6 a. m. de Lima, sin domingos y no antes de la apertura de la versión |
| RF-002-2 | Elegir la versión vigente: abierta, sin pasar su corte, la más reciente |
| RF-002-3 | Crear matrícula con prueba gratis una sola vez por alumno |
| RF-002-4 | Distribuir los temas de lunes a sábado según la secuencia por rondas de cursos |
| RF-002-5 | Mostrar solo temas publicados (`publicaciones_version`) |
| RF-002-6 | Pausar y retomar el plan según Premium y prueba |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-002-1 | Consistencia | La matrícula la crea el servidor (`prepararCuenta`); el alumno no puede crearla (reglas) |
| RNF-002-2 | Exactitud | Todo cálculo de fecha usa la zona America/Lima |
| RNF-002-3 | Rendimiento | El temario se lee en 1 documento (`curriculos/{version}`) |
| RNF-002-4 | Resiliencia | Si falla la ruta personalizada, el Inicio se muestra igual |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1–1.4, RF-002-1 | `domain/services/calcular_inicio_academico_service.dart`, `functions/src/cuenta/preparar_cuenta.js` | `calcular_inicio_academico_service_test.dart`, `functions/test/preparar_cuenta.test.js` |
| CA-1.5–1.7, RF-002-2/3 | `functions/src/cuenta/preparar_cuenta.js` | `functions/test/preparar_cuenta.test.js` |
| CA-1.8 | `presentation/preparar_plan.dart` | `test/features/enrollment/preparar_plan_test.dart` |
| CA-2.1–2.5 | `lib/app/inicio/inicio_page.dart`, `contexto_academico.dart`, `academic/domain/services/semana_plan_service.dart` | `test/app/inicio_page_test.dart`, `contexto_academico_test.dart`, `semana_plan_service_test.dart` |
| RF-002-4 | `academic/domain/services/calendario_academico_service.dart`, `secuencia_academica_service.dart` | `calendario_academico_service_test.dart`, `secuencia_academica_service_test.dart`, `test/tool/curriculo_v1_test.dart` |
| CA-3.1–3.4 | `domain/pausa_plan.dart`, `functions/src/comun/pausa.js` | `test/features/enrollment/pausa_plan_test.dart`, `functions/test/pausa.test.js` |
| RNF-002-1 | `firestore.rules` | `reglas/reglas.test.js` («matriculas: …») |
