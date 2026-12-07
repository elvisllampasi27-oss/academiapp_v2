# Especificación: Premium, cupones y pagos

- **Id:** `008-premium-pagos` · **Módulo:** `lib/features/premium`, `lib/admin/pagos`
- **Estado:** retroactiva (6 dic 2026)
- **Funciones:** `cotizarPremiumWeb`, `cobrarPremiumWeb` (Culqi), `verificarCompraPlay` (Google Play)

## 1. Contexto y problema

La academia se sostiene con un pago único accesible (S/ 29 por 90 días, no
se renueva solo). En Ayacucho se paga sobre todo con Yape; en la web se
cobra con Culqi (Yape y tarjeta con 3DS) y en Android, por política de Play,
solo con Google Play Billing. Hay becas y cupones de descuento.

## 2. Historias de usuario

### HU-1 · Pagar en la web con Culqi (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | estoy en la web | toco Premium | se abre la página de pago, sin Yape manual |
| CA-1.2 | pago con Yape o tarjeta | el cobro sale bien | recibo 90 días una sola vez |
| CA-1.3 | tarjeta con 3DS | pago | primero me pide autenticar, luego cobra |
| CA-1.4 | Culqi rechaza | — | veo el mensaje de Culqi y no recibo Premium |
| CA-1.5 | tengo Premium vigente o estoy en la prueba | compro | los días se suman al final |

### HU-2 · Pagar con Yape/Plin y comprobante (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | pagué por Yape | registro el N.º de operación (y cupón si tengo) | el pago queda «en revisión» |
| CA-2.2 | el admin lo verifica | lo aprueba | en una transacción se suman los días, se cuenta el cupón y se anota en `registro_admin` |
| CA-2.3 | la misma operación | se registra dos veces | el id `{metodo}__{operacion}` lo impide |

### HU-3 · Comprar en Android (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | estoy en Android | abro Premium | no veo Yape, cupones ni Culqi; si el producto no existe en Play, el botón está apagado |
| CA-3.2 | compro | el servidor verifica el token | recibo 90 días, se registra y se consume |
| CA-3.3 | la misma compra | llega dos veces | no suma días de nuevo |
| CA-3.4 | un token de otra cuenta | se envía | no sirve |
| CA-3.5 | la compra quedó a medias | vuelvo a la app | se activa sola |
| CA-3.6 | pago pendiente / cancelo | — | lo avisa / no muestra error |

### HU-4 · Cupones y becas (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-4.1 | un cupón vigente (activo, sin vencer, con usos) | lo aplico | precio con descuento, precio fijo o beca (S/ 0) |
| CA-4.2 | un cupón inexistente, desactivado, vencido o agotado | — | no se aplica |
| CA-4.3 | una beca | se canjea | sin cobro, una vez por alumno y respetando el límite |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-008-1 | Cotizar y cobrar en céntimos de sol, solo con token de Culqi |
| RF-008-2 | Sumar Premium a lo que le queda (`premiumHasta`) |
| RF-008-3 | Si el plan estaba en pausa, al comprar retomarlo el lunes (spec 002) |
| RF-008-4 | Precio, días y llave pública editables en el panel (`config/academia`) |
| RF-008-5 | Distinguir prueba gratis de Premium pagado |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-008-1 | Seguridad | La llave secreta de Culqi es un secreto de Functions; la app solo tiene la pública |
| RNF-008-2 | Seguridad | Solo el admin cambia Premium, cupones y configuración (reglas) |
| RNF-008-3 | Auditoría | Los pagos nunca se borran |
| RNF-008-4 | Privacidad | La cuenta ofuscada para Play no lleva datos personales |
| RNF-008-5 | Cumplimiento | Términos, devoluciones y Libro de Reclamaciones publicados (spec 011) |

## 5. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, CA-2.1, CA-3.1, CA-4.1/4.2, RF-008-5 | `presentation/premium_page.dart`, `domain/cupon.dart`, `domain/pago.dart` | `test/features/premium/premium_test.dart` |
| CA-1.2–1.5, CA-4.3, RF-008-1 | `functions/src/premium/cobro_culqi.js` | `functions/test/cobro_culqi.test.js` |
| CA-3.2–3.6, RF-008-3 | `domain/compra_play.dart`, `functions/src/premium/compra_play.js` | `test/features/premium/compra_play_test.dart`, `functions/test/compra_play.test.js` |
| CA-2.2 | `lib/admin/pagos/` | `test/admin/pagos_admin_test.dart` |
| CA-2.3, RNF-008-2 | `firestore.rules` | `reglas/reglas.test.js` («pagos: …», «premium, cupones y configuración…») |
