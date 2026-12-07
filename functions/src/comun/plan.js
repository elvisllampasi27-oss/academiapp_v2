'use strict';

/**
 * Plan del estudiante (gratis o Premium) y las reglas de la academia que
 * edita el administrador en el panel (documento config/academia).
 */
const CONFIGURACION_POR_DEFECTO = Object.freeze({
  precio: 29,
  diasPremium: 90,
  tutorGratis: 3,
  tutorPremium: 20,
  simulacroSoloPremium: true,
});

/** Cuánto vive la copia en memoria de cada instancia (specs/014, RF-014-4). */
const CACHE_MS = 60 * 1000;

/** Una copia por base de datos (en las pruebas, cada una usa la suya). */
const cache = new WeakMap();

/**
 * Lee config/academia con una caché de 60 s por instancia: un cambio en el
 * panel (precio, límites) tarda como mucho un minuto en llegar a todas las
 * funciones, y el examen del sábado o el tutor no la leen en cada llamada.
 */
async function leerConfiguracion(db, ahoraMs = Date.now()) {
  const guardada = cache.get(db);
  if (guardada && ahoraMs < guardada.hastaMs) return guardada.valor;
  const snap = await db.collection('config').doc('academia').get();
  const valor = { ...CONFIGURACION_POR_DEFECTO, ...(snap.exists ? snap.data() : {}) };
  cache.set(db, { valor, hastaMs: ahoraMs + CACHE_MS });
  return valor;
}

/** Premium vigente según usuarios/{uid}.premiumHasta. */
function esPremium(usuario, ahoraMs = Date.now()) {
  const hasta = usuario && usuario.premiumHasta;
  return Boolean(hasta && typeof hasta.toMillis === 'function' && hasta.toMillis() > ahoraMs);
}

/** Dudas al tutor por día según el plan. */
function limiteTutor(configuracion, premium) {
  const valor = premium ? configuracion.tutorPremium : configuracion.tutorGratis;
  return Math.max(0, Number(valor) || 0);
}

module.exports = { CONFIGURACION_POR_DEFECTO, leerConfiguracion, esPremium, limiteTutor };
