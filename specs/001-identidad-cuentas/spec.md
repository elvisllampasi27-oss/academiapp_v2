# Especificación: Identidad y cuentas

- **Id:** `001-identidad-cuentas` · **Módulo:** `lib/features/identity`
- **Estado:** retroactiva (reconstruida del producto el 6 dic 2026)
- **Funciones:** `eliminarMiCuenta`, `eliminarCuentaAlumno`

## 1. Contexto y problema

El postulante necesita entrar rápido desde el celular o la web, con la
cuenta que ya usa (Google) o con correo, y que su avance quede guardado.
La academia necesita saber a qué carrera postula para orientar el contenido,
y la ley exige que pueda eliminar su cuenta.

## 2. Historias de usuario

### HU-1 · Crear cuenta con correo (P1)

Como **postulante** quiero registrarme con correo, contraseña, nombre y
carrera para empezar a estudiar.

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | un correo válido y contraseñas que coinciden | envío el registro | se crea la cuenta en Auth y el perfil de estudiante activo con su carrera |
| CA-1.2 | contraseñas distintas | envío el registro | veo el aviso y no se crea nada |
| CA-1.3 | Auth crea la cuenta pero falla guardar el perfil | se registra | la cuenta de Auth se elimina (no queda a medias) |
| CA-1.4 | el selector de carrera | lo abro | veo una hoja con buscador de las carreras de la UNSCH |

### HU-2 · Entrar con Google (P1)

Como **postulante** quiero entrar con Google sin escribir contraseña.

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-2.1 | es mi primera vez | elijo mi cuenta de Google | me pide completar el perfil (nombre, carrera) |
| CA-2.2 | ya tengo perfil | elijo mi cuenta | entro directo |
| CA-2.3 | cierro la ventana de Google | — | no aparece ningún error |
| CA-2.4 | cancelo completar el perfil | — | se cierra la sesión |

### HU-3 · Iniciar y recuperar sesión (P1)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-3.1 | soy estudiante activo | inicio sesión | entro al Inicio |
| CA-3.2 | mi cuenta está inactiva o no tiene perfil | inicio sesión | se cierra la sesión con un mensaje claro |
| CA-3.3 | soy administrador | intento entrar a la app del alumno | no me deja (el admin usa el panel) |
| CA-3.4 | credenciales inválidas | inicio sesión | veo un mensaje amigable, sin códigos de Firebase |
| CA-3.5 | olvidé la contraseña | escribo mi correo | recibo el correo de recuperación (el correo se limpia de espacios; uno mal formado no llega al proveedor) |
| CA-3.6 | ya había iniciado sesión | abro la app | entro sin volver a escribir nada |

### HU-4 · Eliminar mi cuenta (P2)

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-4.1 | tengo Premium vigente o un pago en revisión | abro «Eliminar mi cuenta» | me avisa los días que pierdo y que no hay reembolso |
| CA-4.2 | — | escribo ELIMINAR y mi contraseña (o vuelvo a elegir Google) | se borran mis datos, mis comprobantes y al final mi acceso |
| CA-4.3 | falla el borrado | — | veo el motivo, la sesión sigue y puedo reintentar |
| CA-4.4 | tenía pagos | se elimina la cuenta | los pagos quedan con monto y operación, sin mi nombre |

## 3. Requisitos funcionales

| Id | El sistema debe… | HU |
|---|---|---|
| RF-001-1 | Registrar con correo y contraseña (mínimo de longitud) y guardar nombre (1-80 letras) y carrera (lista UNSCH, ≤120 letras, sin duplicados) | HU-1 |
| RF-001-2 | Iniciar sesión con Google: ventana emergente en web, hoja nativa en Android | HU-2 |
| RF-001-3 | Rechazar cuentas inactivas, sin perfil o de administrador en la app del alumno | HU-3 |
| RF-001-4 | Traducir los códigos de error de Firebase Auth a mensajes del dominio | HU-3 |
| RF-001-5 | Enviar correo de recuperación de contraseña | HU-3 |
| RF-001-6 | Eliminar la cuenta en orden: datos → comprobantes → acceso, con reintento seguro | HU-4 |
| RF-001-7 | Permitir al estudiante cambiar solo su nombre, carrera y avatar | — |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-001-1 | Seguridad | El estudiante no puede cambiar su plan, rol ni estado (reglas de Firestore) |
| RNF-001-2 | Seguridad | Nadie lee el perfil de otro, salvo el administrador |
| RNF-001-3 | Seguridad | Eliminar exige un ingreso reciente |
| RNF-001-4 | Privacidad | Los registros que quedan tras eliminar no llevan datos personales |
| RNF-001-5 | Usabilidad | Ningún error interno se muestra en crudo |

## 5. Casos límite

- Doble registro con el mismo correo → mensaje «ya existe».
- Sesión guardada cuyo perfil fue borrado → se cierra.
- El acceso ya no existía al eliminar → termina bien igual.

## 6. Trazabilidad

| Criterio | Código | Prueba |
|---|---|---|
| CA-1.1, CA-1.3 | `domain/services/registrar_estudiante_service.dart` | `test/features/identity/domain/services/registrar_estudiante_service_test.dart`, `registrar_estudiante_carrera_test.dart` |
| CA-1.2, CA-1.4, CA-3.4 | `presentation/pages/registro_page.dart`, `login_page.dart` | `test/features/identity/presentation/pantallas_autenticacion_test.dart` |
| CA-2.1–2.4 | `domain/services/iniciar_sesion_google_service.dart`, `completar_perfil_service.dart` | `google_y_perfil_service_test.dart`, `pantallas_autenticacion_test.dart` |
| CA-3.1–3.3 | `domain/services/iniciar_sesion_estudiante_service.dart` | `iniciar_sesion_estudiante_service_test.dart` |
| CA-3.5 | `domain/services/recuperar_contrasena_service.dart` | `recuperar_contrasena_service_test.dart` |
| CA-3.6 | `domain/services/recuperar_sesion_estudiante_service.dart` | `recuperar_sesion_estudiante_service_test.dart` |
| RF-001-1 | `domain/values/validacion_credenciales.dart`, `carreras_unsch.dart` | `validacion_credenciales_test.dart` |
| RF-001-4, RNF-001-5 | `infrastructure/services/codigos_error_firebase_auth.dart`, `presentation/messages/mensajes_autenticacion.dart` | `codigos_error_firebase_auth_test.dart`, `mensajes_autenticacion_test.dart` |
| CA-4.1–4.4, RNF-001-3/4 | `presentation/pages/eliminar_cuenta_page.dart`, `functions/src/cuenta/eliminar_cuenta.js` | `test/features/identity/eliminar_cuenta_test.dart`, `functions/test/eliminar_cuenta.test.js` |
| RNF-001-1/2, RF-001-7 | `firestore.rules` | `reglas/reglas.test.js` («perfil: …») |
