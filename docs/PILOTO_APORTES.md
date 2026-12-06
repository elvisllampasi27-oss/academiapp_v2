# Piloto de Aportes

Lo que hay que hacer, en orden, cuando el proyecto nuevo ya tiene Blaze y
pasó por `docs/LANZAMIENTO.md` (sección 1). Nada de esto se hace con el
proyecto viejo.

## 1. Desplegar

```powershell
firebase deploy --only firestore,storage
cd functions; npm ci; cd ..
firebase deploy --only functions
```

- Al desplegar `storage`, la consola pregunta si Storage puede leer
  Firestore: **sí** (las reglas de Aportes lo usan para saber si un aporte
  está «subiendo» o publicado).
- La primera vez pide activar algunas APIs (Eventarc para
  `prepararDescargaAporte`, Cloud Scheduler para `limpiarSubidasAportes`):
  aceptar.
- Los índices nuevos tardan unos minutos en construirse (Firestore →
  Índices). Mientras tanto el scroll puede decir «No se pudieron cargar».

Funciones de Aportes:

| Función | Para qué |
|---|---|
| `pedirSubidaAporte`, `confirmarSubidaAporte` | Subir (cuotas, huella, revisa el archivo real) |
| `decidirAporte` | Aprobar, no publicar, ocultar, volver a revisar (panel) |
| `marcarAporte`, `pedirTemaAporte` | Me gusta, guardar y pedir tema (alumnos) |
| `prepararDescargaAporte` | Arma la descarga con marca de agua al publicar un PDF o fotos |
| `limpiarSubidasAportes` | Cada hora, descarta subidas que quedaron a medias |

## 2. Encender solo para ti

Panel → **Aportes** → interruptor encendido → **Solo administradores**.
Los docentes aprobados ya pueden subir; el scroll solo lo ven los
administradores hasta que elijas 10 %, 50 % o Todos.
Así nadie más ve la pestaña mientras pruebas.

## 3. Prueba de punta a punta (con el celular)

Con dos cuentas: la tuya (administrador) y otra de Gmail como docente.

1. Con la cuenta docente: Perfil → «¿Eres docente?» → enviar la
   solicitud. En el panel → Solicitudes → aprobarla.
2. Docente: Perfil → «¿Eres docente?» → **Aportes** → Subir: un **video**
   corto, un **PDF** y unas **fotos**. En «Mis aportes» deben quedar
   «En revisión».
3. Panel → Aportes → Por revisar: abre cada uno, mira el archivo y
   **Aprobar y publicar**. Rechaza uno con motivo y revisa que el docente
   lo vea.
4. En el PDF y las fotos publicados, el detalle debe decir
   «Descarga: Lista, con marca de agua» (tarda unos segundos).
5. Con tu cuenta, en la app: pestaña **Aportes**.
   - El video se reproduce y se pausa al cambiar de pestaña.
   - Me gusta y Guardar; luego Perfil → **Mis guardados**.
   - **Descargar** el PDF: debe traer «Sinchi - <docente>» en cada página.
   - «⋯» → Reportar: llega a Reportes de la app.
   - Filtra un tema sin aportes → **Pedir este tema**; con la cuenta
     docente, al subir debe salir en «Lo que piden los alumnos».
6. Ocultar un aporte desde el panel: debe desaparecer del scroll.

Si algo falla: `firebase functions:log --only <función>` y mándame lo que
salga.

## 4. Piloto

- **Quiénes:** 3 a 5 docentes aprobados y un grupo de alumnos.
- **Cuánto:** 2 semanas.
- **Cómo se abre:** primero **10 %** de alumnos una semana; si va bien,
  **50 %**.
- **Qué mirar cada día:**
  - Panel → Aportes: cuántos llegan y cuántos se publican.
  - Reportes de la app de tipo «Aporte».
  - Firebase → Uso y facturación: que el gasto vaya muy por debajo de los
    USD 20 del presupuesto (lo que más pesa es Storage por los videos).
- **Para decidir (parte 7):** si los alumnos lo usan (me gusta, guardados,
  pedidos), si los docentes suben sin ayuda, y el costo por mes. Con eso se
  define la meta del tercio de beca.

Para apagarlo en cualquier momento: el interruptor del panel.
