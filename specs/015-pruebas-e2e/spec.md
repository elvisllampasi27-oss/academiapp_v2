# Especificación: Pruebas de punta a punta (E2E)

- **Id:** `015-pruebas-e2e` · **Rama:** `feat/015-pruebas-e2e`
- **Estado:** aprobada (SDD: escrita antes del código, 6 dic 2026)
- **Pedido original:** «Probar los flujos completos como los usaría un alumno, no solo piezas sueltas.»

## 1. Contexto y problema

Hay unas 620 pruebas unitarias, de widgets, de funciones y de reglas, pero
ninguna recorre la app entera arrancando desde `main`: bienvenida → cuenta →
plan → clase → práctica. Un error en cómo se unen las piezas (navegación,
dependencias) no lo detecta ninguna prueba actual.

## 2. Historias de usuario (flujos a cubrir)

| Id | Flujo | Dado | Cuando | Entonces |
|---|---|---|---|---|
| E2E-1 | Registro y primer día | un postulante nuevo | abre la app, crea su cuenta y se prepara su plan | llega al Inicio con su bienvenida y los temas de su día |
| E2E-2 | Clase y práctica | un alumno con plan | abre un tema, ve la clase, hace la práctica y la envía | ve la corrección y el tema aparece como practicado en el Inicio |
| E2E-3 | Examen semanal | un alumno en sábado de su semana 1 | abre Exámenes, confirma y envía el examen | ve su nota y su puesto en el ranking; no puede darlo otra vez |
| E2E-4 | Plan en pausa y Premium | un alumno cuya prueba terminó | abre Inicio y va a Premium | ve el plan en pausa y la opción de pago |
| E2E-5 | Panel | un administrador | entra al panel, publica un aviso | el aviso queda listado como activo |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-015-1 | Usar `integration_test` de Flutter arrancando la app real (`AcademiApp` / `AppAdmin`) con `Dependencias` de prueba en lugar de `Dependencias.firebase()` |
| RF-015-2 | No tocar producción: datos falsos en memoria (como las pruebas de widgets) |
| RF-015-3 | Correr en el CI en cada pull request (Linux con pantalla virtual) |
| RF-015-4 | Poder correrse también en el celular y en Chrome desde la PC |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-015-1 | Rapidez | Toda la suite E2E en menos de 5 minutos en el CI |
| RNF-015-2 | Estabilidad | Sin esperas fijas (`sleep`); se espera a que aparezca lo que se busca |
| RNF-015-3 | Evidencia | Capturas de pantalla de cada flujo para el informe |

## 5. Fuera de alcance

- Pagos reales con Culqi o Google Play (se prueban en sus módulos con fakes).
- E2E contra Firebase real o emuladores (posible mejora).
