# Estado de Sinchi

Última actualización: 6 de diciembre de 2026 (PR #46).

Este archivo dice **hasta dónde llegó la app** y **qué sigue**. Es lo
primero que hay que leer para retomar el trabajo, junto con
`LANZAMIENTO.md` (pasos para publicar), `ARQUITECTURA.md` (dónde va cada
cosa) y `PILOTO_APORTES.md`. Se actualiza al cerrar cada etapa.

## En una línea

La app y el panel están **en producción en la web** (`sinchi-165c8`), con
temario cargado, matrícula automática y pago web con Culqi **en modo
prueba**. Android funciona en pruebas internas; falta Play Store. Falta
sobre todo **contenido** (videos, prácticas y exámenes).

## Qué hace la app hoy

| Módulo | Estado |
|---|---|
| Cuenta: correo y contraseña, Google (web: ventana emergente; Android: hoja nativa), recuperar contraseña, eliminar cuenta | ✅ Producción |
| Matrícula automática con prueba gratis (hasta el lunes después del primer examen semanal; corte 6 a. m.; nunca empieza domingo) | ✅ |
| Plan diario por versión académica (Ciclo 2027-I: 17 cursos, 205 temas, 73 días) y pausa al acabar la prueba o el Premium | ✅ |
| Clases por tema (video, separata, preguntas dentro de la clase) | ✅ Código listo · falta contenido |
| Prácticas con corrección y modelo del alumno (BKT, «Para reforzar») | ✅ Código listo · faltan preguntas |
| Examen semanal, ranking, historial y promedio; exámenes pasados | ✅ Código listo · faltan exámenes |
| Tutor con IA (Gemini), 3 dudas al día gratis y 20 con Premium | ✅ |
| Recordatorios locales (temas, pendientes, examen) | ✅ Android |
| Premium de pago único: web con Culqi (Yape y tarjeta, 3DS), Yape/Plin con comprobante, cupones y becas | ✅ Web en modo prueba |
| Premium en Android con Google Play Billing (`sinchi_premium`) | ⏳ Código listo · falta Play Console |
| Aportes de docentes (scroll estilo TikTok, revisión humana, Me gusta, Guardar, descarga con marca de agua) | ✅ Piloto en marcha |
| Reportes de la app, avisos, seminarios y en vivos | ✅ |
| Panel: resumen, analítica, estudiantes, pagos, cupones y becas, versiones y matrículas, ranking, avisos, cursos y temas, exámenes, docentes, clases, en vivos, aportes, reportes, estado del sistema, configuración | ✅ `/admin/` |

## Producción

- **Proyecto Firebase:** `sinchi-165c8` (cuenta Gmail de Sinchi), plan
  Blaze por la **prueba gratuita de Google Cloud, que vence el 5 de marzo de
  2027**: antes de esa fecha hay que pasar a cuenta pagada o el proyecto se
  suspende. Presupuesto con alertas al 50, 80 y 100 %.
- **Servicios:** Firestore `nam5`, Storage `US-EAST1` (con CORS para la
  web), 27 Cloud Functions en `us-central1` (Node 22), Hosting.
- **Secretos** (nombres; los valores nunca van a git):
  `GEMINI_API_KEY`, `CULQI_LLAVE_SECRETA` (hoy la de prueba),
  `CORREO_CLAVE_APP` (envía la constancia del Libro de Reclamaciones).
- **Web** (`https://sinchi-165c8.web.app`):

| Ruta | Qué es | En git |
|---|---|---|
| `/` | Portada (precios, cursos, contacto, video de matrícula) | Sí |
| `/app/` | App del alumno (Flutter web) | No, se compila |
| `/admin/` | Panel (Flutter web) | No, se compila |
| `/premium/` | Pago con Culqi | Sí |
| `/terminos/`, `/devoluciones/`, `/privacidad/`, `/eliminar-cuenta/` | Páginas legales | Sí |
| `/libro-de-reclamaciones/` | Hoja virtual (función `registrarReclamo`) | Sí |

- **Google:** el Web client de OAuth tiene `sinchi-165c8.web.app` y su
  `/__/auth/handler`; hay un cliente Android con `pe.sinchi.academia` y la
  SHA-1 de depuración. **Para Play Store hay que agregar la SHA-1 de la
  firma de Play** o el inicio con Google fallará en la versión publicada.
- El proyecto viejo `academiapp-v2-7b9ce` (alias `curso` en `.firebaserc`)
  queda solo para prácticas. Antes de cada despliegue, la primera línea
  debe decir `Deploying to 'sinchi-165c8'`.

## Cómo publicar

```powershell
# Reglas, funciones o páginas
firebase deploy --only firestore:rules            # reglas
firebase deploy --only functions:<nombre>         # una función
firebase deploy --only hosting                    # páginas

# App y panel en la web (cuando cambia código Flutter)
flutter build web --release --base-href /app/ -o hosting/app
flutter build web --release -t lib/main_admin.dart --base-href /admin/ -o hosting/admin
firebase deploy --only hosting
```

Si un despliegue de funciones falla con «Timeout after 10000»:
`$env:FUNCTIONS_DISCOVERY_TIMEOUT=60` en esa ventana y repetir.

## Decisiones vigentes

- Premium: **S/ 29 por 90 días**, pago único, no se renueva solo. Si se
  compra durante la prueba, los días se suman al final.
- **Sin reembolso** una vez activado, salvo cobro duplicado, pago que no se
  activó o compra anulada por Sinchi.
- La prueba gratis incluye todo (se guarda como Premium hasta su fin).
- Atención: todos los días, de 8 a. m. a 8 p. m.
- En Android solo se cobra con Google Play (política de Play); en la web,
  con Culqi.
- La portada no menciona la app de Android hasta que esté en Play Store.
- Aportes no depende de Premium: lo decide el interruptor del panel
  (hoy en «Todos»). «Solo administradores» solo limita quién ve el scroll;
  los docentes aprobados suben siempre que Aportes esté encendido.
- Ícono de notificación: el puma de la app. La esfera de puntos es solo del
  panel y del tutor.
- Ajustes del calendario desde el panel (día del examen, duración de la
  prueba): descartado por ahora; el sábado está en muchos archivos y
  arriesga exámenes y ranking.

## Aportes: cómo se sube

Perfil → ¿Eres docente? → solicitud → aprobar en panel → Aportes → Subir.
Video MP4 de hasta 3 min y 300 MB (mejor vertical; con Manim:
`manim -qh -r 1080,1920 archivo.py Escena`). Luego panel → Aportes →
Aprobar y publicar. Hay un video publicado de prueba.

## Pendiente, en orden

1. **Contenido:** videos, separatas, preguntas de práctica y exámenes;
   publicar más días del ciclo desde el panel (Versiones). El video de
   matrícula va en `hosting/video/matricula.mp4`.
2. **Culqi:** esperar la validación; al aprobar, poner la llave pública de
   producción en el panel y la secreta con
   `firebase functions:secrets:set CULQI_LLAVE_SECRETA`.
3. **Antes de abrir al público:** borrar el reclamo de prueba
   (`reclamos/LR-2026-000001`, `contadores/reclamos_2026`), App Check,
   copias de seguridad semanales de Firestore y una pantalla del panel para
   responder reclamos.
4. **Play Store:** Play Console, producto `sinchi_premium`, SHA-1 de la
   firma de Play en Firebase, publicar (ver `PUBLICAR_ANDROID.md`).
5. **Dependencias:** quitar el aviso KGP (`flutter pub upgrade`, probar,
   commitear `pubspec.lock`).
6. **Antes del 5 de marzo de 2027:** cuenta de Google Cloud pagada.
7. **Aportes, parte 7:** beca para docentes y decisión con los números del
   piloto.

## Historial reciente

| PR | Qué |
|---|---|
| #37 | Paso al proyecto de producción `sinchi-165c8` |
| #38 | Regla de Storage de comprobantes corregida |
| #39 | Culqi «disponible pronto» mientras no haya llave |
| #40 | El seed crea la versión académica en un proyecto nuevo |
| #41 | Portada, términos, devoluciones y Libro de Reclamaciones |
| #42 | App del alumno en `/app/` |
| #43 | Google en la web vuelve al mismo dominio |
| #44 | Estilo nuevo de `/premium/` |
| #45 | Los docentes aprobados suben aportes aunque solo vean los admins |
| #46 | Google en Android con la hoja nativa (google_sign_in) |
