'use strict';

/**
 * Las funciones de Aportes que llama la app. La lógica vive en subida.js
 * (se prueba sin Firebase); aquí solo se arma lo de Firebase.
 *
 * App Check todavía no está activo en la app: cuando lo esté, estas
 * funciones pasan a onCall({ enforceAppCheck: true }, ...).
 */
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const { Timestamp } = require('firebase-admin/firestore');
const { leerConfiguracionAportes } = require('./configuracion');
const { pedirSubida, confirmarSubida } = require('./subida');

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

module.exports = { pedirSubidaAporte, confirmarSubidaAporte };
