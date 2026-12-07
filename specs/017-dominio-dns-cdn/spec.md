# Especificación: Dominio propio, DNS y CDN

- **Id:** `017-dominio-dns-cdn` · **Rama:** `feat/017-dominio-dns-cdn`
- **Estado:** borrador (falta decidir el dominio; 6 dic 2026)
- **Pedido original:** «Que Sinchi tenga su propia dirección y no `sinchi-165c8.web.app`.»

## 1. Contexto y problema

La dirección actual es la que da Firebase. Para la confianza del alumno, para
Culqi y para Google (inicio de sesión), Sinchi necesita un dominio propio con
HTTPS, servido desde la CDN de Firebase Hosting.

## 2. Historias de usuario

| Id | Dado | Cuando | Entonces |
|---|---|---|---|
| CA-1.1 | el dominio está conectado | entro a `https://[dominio]` | veo la portada con candado (SSL emitido por Firebase) |
| CA-1.2 | — | entro a `https://app.[dominio]` o `https://[dominio]/app/` | abre la app del alumno |
| CA-1.3 | — | entro a `https://www.[dominio]` | me redirige al dominio principal |
| CA-1.4 | estoy en el dominio nuevo | entro con Google | vuelvo al mismo dominio sin error |
| CA-1.5 | — | consulto los DNS | hay registros A/TXT de Firebase, y los registros están documentados |

## 3. Requisitos funcionales

| Id | El sistema debe… |
|---|---|
| RF-017-1 | Conectar el dominio en Firebase Hosting (verificación TXT + registros A) |
| RF-017-2 | Agregar el dominio a los dominios autorizados de Firebase Auth y a los orígenes del cliente OAuth web |
| RF-017-3 | Que `opciones_firebase.dart` use el dominio de entrada como `authDomain` (ya lo hace para `web.app`; extender al dominio propio) |
| RF-017-4 | Actualizar CORS de Storage y el dominio en Culqi |

## 4. Requisitos no funcionales

| Id | Categoría | Requisito |
|---|---|---|
| RNF-017-1 | Seguridad | Solo HTTPS (Hosting redirige http → https) |
| RNF-017-2 | Rendimiento | Contenido servido por la CDN global de Firebase Hosting |

## 5. Preguntas abiertas

- [NECESITA ACLARACIÓN] ¿`sinchi.pe` (pago, NIC.pe), otro `.com`, o un subdominio gratuito para la entrega?
