'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const {
  CONFIG_APORTES_POR_DEFECTO,
  normalizarConfiguracion,
  leerConfiguracionAportes,
  reiniciarCacheAportes,
  cubetaAportes,
  puedeVerAportes,
} = require('../src/aportes/configuracion');

test.beforeEach(() => reiniciarCacheAportes());

test('sin documento, Aportes queda apagado y solo para admin', async () => {
  const config = await leerConfiguracionAportes(firestoreFalso({}), 0);
  assert.deepStrictEqual(config, CONFIG_APORTES_POR_DEFECTO);
  assert.strictEqual(config.activo, false);
  assert.strictEqual(config.soloAdmin, true);
  assert.strictEqual(config.maxSegVideo, 180);
});

test('ignora campos desconocidos y valores con tipo equivocado', () => {
  const c = normalizarConfiguracion({
    activo: 'true',
    porcentaje: 250,
    maxSubidasDia: -1,
    topeVistasDia: 12.7,
    claveSecreta: 'no debe pasar',
  });
  assert.strictEqual(c.activo, false);
  assert.strictEqual(c.porcentaje, 100);
  assert.strictEqual(c.maxSubidasDia, CONFIG_APORTES_POR_DEFECTO.maxSubidasDia);
  assert.strictEqual(c.topeVistasDia, 12);
  assert.strictEqual('claveSecreta' in c, false);
});

test('la caché dura 60 s por instancia', async () => {
  const db = firestoreFalso({ config: { funciones: { activo: true } } });
  assert.strictEqual((await leerConfiguracionAportes(db, 0)).activo, true);

  db.datos.config.funciones = { activo: false };
  assert.strictEqual((await leerConfiguracionAportes(db, 59_000)).activo, true);
  assert.strictEqual((await leerConfiguracionAportes(db, 60_000)).activo, false);
});

test('cubeta estable de 0 a 99 (los mismos valores que la app)', () => {
  assert.strictEqual(cubetaAportes('alumno'), 89);
  assert.strictEqual(cubetaAportes('otro'), 41);
  assert.strictEqual(cubetaAportes('jefe'), 21);
  assert.strictEqual(cubetaAportes('kXq3Zp9LmN2wT7vR1sYb4cDe5fG6'), 87);
  assert.strictEqual(cubetaAportes(''), 61);
});

test('quién ve Aportes según los interruptores', () => {
  const base = normalizarConfiguracion({ activo: true, soloAdmin: false, porcentaje: 50 });
  assert.strictEqual(puedeVerAportes(base, { uid: 'otro', esAdmin: false }), true); // cubeta 41
  assert.strictEqual(puedeVerAportes(base, { uid: 'alumno', esAdmin: false }), false); // cubeta 89

  const soloAdmin = normalizarConfiguracion({ activo: true, soloAdmin: true, porcentaje: 100 });
  assert.strictEqual(puedeVerAportes(soloAdmin, { uid: 'otro', esAdmin: false }), false);
  assert.strictEqual(puedeVerAportes(soloAdmin, { uid: 'jefe', esAdmin: true }), true);

  const apagado = normalizarConfiguracion({ activo: false, soloAdmin: false, porcentaje: 100 });
  assert.strictEqual(puedeVerAportes(apagado, { uid: 'jefe', esAdmin: true }), false);
});
