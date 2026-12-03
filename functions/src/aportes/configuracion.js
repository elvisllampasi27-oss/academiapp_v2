'use strict';

/**
 * Interruptores y límites de Aportes (documento config/funciones). Lo edita
 * el administrador en el panel. Cada función de Aportes lo lee primero y se
 * niega si la función está apagada.
 *
 * Los valores por defecto son los de un sistema apagado: si el documento no
 * existe o trae basura, nadie sube ni ve nada (fallar cerrado).
 */
const CONFIG_APORTES_POR_DEFECTO = Object.freeze({
  activo: false,
  soloAdmin: true,
  porcentaje: 0,
  topeVistasDia: 40,
  topeGlobalSubidasDia: 15,
  maxSubidasDia: 3,
  maxPendientes: 5,
  esperaSegundos: 60,
  maxSegVideo: 180,
  maxBytesVideo: 300 * 1000 * 1000,
  maxBytesPdf: 5 * 1000 * 1000,
  maxFotos: 10,
  maxBytesFoto: 1000 * 1000,
  reputacionVentana: 10,
  reputacionUmbral: 7,
  terminosVersion: 1,
});

/** Cuánto vive la copia en memoria de cada instancia. */
const CACHE_MS = 60 * 1000;

let cache = null;

/** Deja solo campos conocidos y con el tipo correcto. */
function normalizarConfiguracion(datos) {
  const d = CONFIG_APORTES_POR_DEFECTO;
  const m = datos && typeof datos === 'object' ? datos : {};
  const logico = (k) => (typeof m[k] === 'boolean' ? m[k] : d[k]);
  const entero = (k) => {
    const v = m[k];
    return typeof v === 'number' && Number.isFinite(v) && v >= 0 ? Math.floor(v) : d[k];
  };
  const salida = {};
  for (const k of Object.keys(d)) {
    salida[k] = typeof d[k] === 'boolean' ? logico(k) : entero(k);
  }
  salida.porcentaje = Math.min(100, salida.porcentaje);
  return Object.freeze(salida);
}

/**
 * Lee config/funciones con una caché de 60 s por instancia: un cambio en el
 * panel tarda como mucho un minuto en llegar a todas las funciones.
 */
async function leerConfiguracionAportes(db, ahoraMs = Date.now()) {
  if (cache && ahoraMs < cache.hastaMs) return cache.valor;
  const snap = await db.collection('config').doc('funciones').get();
  const valor = normalizarConfiguracion(snap.exists ? snap.data() : null);
  cache = { valor, hastaMs: ahoraMs + CACHE_MS };
  return valor;
}

/** Solo para las pruebas. */
function reiniciarCacheAportes() {
  cache = null;
}

/**
 * Cubeta estable de 0 a 99 para un uid (FNV-1a de 32 bits sobre UTF-8).
 * El mismo uid cae siempre en la misma cubeta, en la app y aquí: así el
 * «porcentaje» de alumnos con Aportes no cambia en cada apertura.
 * Se multiplica por partes para que dé lo mismo en Dart web.
 */
function cubetaAportes(uid) {
  let h = 0x811c9dc5;
  for (const byte of Buffer.from(String(uid), 'utf8')) {
    h = (h ^ byte) >>> 0;
    // h * 16777619 mod 2^32, con 16777619 = 2^24 + 403.
    h = (h * 403 + (h & 0xff) * 16777216) % 4294967296;
  }
  return h % 100;
}

/** ¿Este usuario ve Aportes (el scroll)? */
function puedeVerAportes(config, { uid, esAdmin }) {
  if (!config.activo) return false;
  if (esAdmin) return true;
  if (config.soloAdmin) return false;
  return cubetaAportes(uid) < config.porcentaje;
}

module.exports = {
  CONFIG_APORTES_POR_DEFECTO,
  normalizarConfiguracion,
  leerConfiguracionAportes,
  reiniciarCacheAportes,
  cubetaAportes,
  puedeVerAportes,
};
