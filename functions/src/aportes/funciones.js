'use strict';

/**
 * Las funciones de Aportes que llama la app. La lógica vive en subida.js
 * (se prueba sin Firebase); aquí solo se arma lo de Firebase.
 *
 * App Check todavía no está activo en la app: cuando lo esté, estas
 * funciones pasan a onCall({ enforceAppCheck: true }, ...).
 */
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const admin = require('firebase-admin');
const { Timestamp } = require('firebase-admin/firestore');
const { leerConfiguracionAportes } = require('./configuracion');
const { pedirSubida, confirmarSubida } = require('./subida');
const { decidir } = require('./decision');
const { marcar, pedirTema } = require('./interaccion');
const { prepararDescarga } = require('./marca_agua');
const { limpiarVencidas } = require('./limpieza');

function sesion(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Inicia sesión.');
  return { uid: request.auth.uid, esAdmin: request.auth.token.admin === true };
}

const pedirSubidaAporte = onCall(async (request) => {
  const { uid, esAdmin } = sesion(request);
  const db = admin.firestore();
  return pedirSubida({
    db,
    uid,
    esAdmin,
    datos: request.data,
    config: await leerConfiguracionAportes(db),
    ahoraMs: Date.now(),
    marca: Timestamp.fromMillis,
  });
});

const confirmarSubidaAporte = onCall(async (request) => {
  const { uid } = sesion(request);
  const db = admin.firestore();
  return confirmarSubida({
    db,
    bucket: admin.storage().bucket(),
    uid,
    aporteId: request.data && request.data.aporteId,
    config: await leerConfiguracionAportes(db),
    ahoraMs: Date.now(),
    marca: Timestamp.fromMillis,
  });
});

/** Aprobar, rechazar, ocultar o reabrir: solo el administrador (panel). */
const decidirAporte = onCall(async (request) => {
  const { uid, esAdmin } = sesion(request);
  if (!esAdmin) throw new HttpsError('permission-denied', 'Solo el administrador.');
  const db = admin.firestore();
  const datos = request.data || {};
  return decidir({
    db,
    admin: { uid, correo: request.auth.token.email },
    aporteId: datos.aporteId,
    accion: datos.accion,
    motivo: datos.motivo,
    config: await leerConfiguracionAportes(db),
    ahoraMs: Date.now(),
    marca: Timestamp.fromMillis,
  });
});

/** Me gusta y guardar, desde el scroll. */
const marcarAporte = onCall(async (request) => {
  const { uid, esAdmin } = sesion(request);
  const db = admin.firestore();
  return marcar({
    db,
    uid,
    esAdmin,
    datos: request.data,
    config: await leerConfiguracionAportes(db),
    ahoraMs: Date.now(),
    marca: Timestamp.fromMillis,
  });
});

/** «Pedir este tema», desde el final del scroll. */
const pedirTemaAporte = onCall(async (request) => {
  const { uid, esAdmin } = sesion(request);
  const db = admin.firestore();
  return pedirTema({
    db,
    uid,
    esAdmin,
    datos: request.data,
    config: await leerConfiguracionAportes(db),
    ahoraMs: Date.now(),
    marca: Timestamp.fromMillis,
  });
});

/** Al publicar un PDF o unas fotos: arma la descarga con marca de agua. */
const prepararDescargaAporte = onDocumentUpdated(
  { document: 'aportes/{aporteId}', memory: '512MiB', timeoutSeconds: 120 },
  (event) => prepararDescarga({
    db: admin.firestore(),
    bucket: admin.storage().bucket(),
    aporteId: event.params.aporteId,
    antes: event.data.before.data(),
    despues: event.data.after.data(),
  }),
);

/** Cada hora: descarta las subidas que quedaron a medias. */
const limpiarSubidasAportes = onSchedule(
  { schedule: 'every 60 minutes', timeZone: 'America/Lima' },
  async () => {
    await limpiarVencidas({
      db: admin.firestore(),
      bucket: admin.storage().bucket(),
      ahoraMs: Date.now(),
      marca: Timestamp.fromMillis,
    });
  },
);

module.exports = {
  pedirSubidaAporte,
  confirmarSubidaAporte,
  decidirAporte,
  marcarAporte,
  pedirTemaAporte,
  prepararDescargaAporte,
  limpiarSubidasAportes,
};
