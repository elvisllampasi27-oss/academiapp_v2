'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const { normalizarConfiguracion } = require('../src/aportes/configuracion');
const {
  diaLima,
  validarPedido,
  rutasDe,
  revisarCuotas,
  pedirSubida,
  confirmarSubida,
} = require('../src/aportes/subida');

const ID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const ID2 = '7a1b2c3d-4e5f-4a6b-9c8d-0e1f2a3b4c5d';
const HASH = 'a'.repeat(64);
const HASH2 = 'b'.repeat(64);
const AHORA = Date.UTC(2026, 11, 3, 15, 0, 0); // 10:00 en Lima
const marca = (ms) => ms;

const CONFIG = normalizarConfiguracion({ activo: true, soloAdmin: false });

const video = (cambios = {}) => ({
  aporteId: ID,
  tipo: 'video',
  titulo: 'Regla de tres compuesta',
  curso: 'Razonamiento Matemático',
  tema: 'Regla de tres',
  duracionSeg: 155,
  bytes: 40_000_000,
  hash: HASH,
  terminosVersion: 1,
  ...cambios,
});

function baseConDocente() {
  return firestoreFalso({ docentes: { ana: { nombre: 'Prof. Ana Q.' } } });
}

/** Storage de mentira: ruta → metadatos. */
function bucketFalso(archivos) {
  return {
    file: (ruta) => ({
      async getMetadata() {
        if (!(ruta in archivos)) throw new Error('No existe');
        return [archivos[ruta]];
      },
    }),
  };
}

const pedir = (db, cambios = {}, extra = {}) => pedirSubida({
  db,
  uid: 'ana',
  esAdmin: false,
  datos: video(cambios),
  config: CONFIG,
  ahoraMs: AHORA,
  marca,
  ...extra,
});

test('día de Lima: a las 23:00 de Lima sigue siendo el mismo día', () => {
  assert.strictEqual(diaLima(Date.UTC(2026, 11, 4, 4, 0)), '2026-12-03');
  assert.strictEqual(diaLima(Date.UTC(2026, 11, 4, 5, 0)), '2026-12-04');
});

test('validación: rechaza lo que no cumple', () => {
  assert.doesNotThrow(() => validarPedido(video(), CONFIG));
  assert.throws(() => validarPedido(video({ aporteId: 'x' }), CONFIG), /aporteId/);
  assert.throws(() => validarPedido(video({ tipo: 'audio' }), CONFIG), /Tipo/);
  assert.throws(() => validarPedido(video({ titulo: 'ab' }), CONFIG), /Título/);
  assert.throws(() => validarPedido(video({ duracionSeg: 181 }), CONFIG), /Duración/);
  assert.throws(() => validarPedido(video({ bytes: 300_000_001 }), CONFIG), /Peso/);
  assert.throws(() => validarPedido(video({ hash: 'XYZ' }), CONFIG), /Huella/);
  assert.throws(() => validarPedido(video({ terminosVersion: 0 }), CONFIG), /términos/);
  assert.throws(
    () => validarPedido(video({ tipo: 'fotos', fotos: 11, bytes: 1000 }), CONFIG),
    /fotos/,
  );
});

test('rutas: una por archivo, dentro de la carpeta del docente', () => {
  assert.deepStrictEqual(rutasDe('ana', ID, 'video', 0), [`aportes/ana/${ID}/video`]);
  assert.deepStrictEqual(rutasDe('ana', ID, 'fotos', 2), [
    `aportes/ana/${ID}/foto-1`,
    `aportes/ana/${ID}/foto-2`,
  ]);
});

test('cuotas: diarias, pendientes, espera, tope global y bandera', () => {
  const dia = diaLima(AHORA);
  const base = { docente: null, global: null, ahoraMs: AHORA, dia, config: CONFIG };
  assert.strictEqual(revisarCuotas(base), null);
  assert.match(revisarCuotas({ ...base, docente: { dia, subidasHoy: 3 } }), /ya subiste 3/);
  assert.strictEqual(revisarCuotas({ ...base, docente: { dia: '2026-12-02', subidasHoy: 3 } }), null);
  assert.match(revisarCuotas({ ...base, docente: { dia, subidasHoy: 1, bandera: true } }), /ya subiste 1/);
  assert.match(revisarCuotas({ ...base, docente: { pendientes: 5 } }), /en revisión/);
  assert.match(revisarCuotas({ ...base, docente: { ultimaSubidaMs: AHORA - 30_000 } }), /Espera/);
  assert.match(revisarCuotas({ ...base, global: { subidas: 15 } }), /cupo/);
  // El admin no tiene cuotas propias, pero sí el tope global.
  assert.strictEqual(revisarCuotas({ ...base, esAdmin: true, docente: { pendientes: 9 } }), null);
  assert.match(revisarCuotas({ ...base, esAdmin: true, global: { subidas: 15 } }), /cupo/);
});

test('pedir: crea el aporte en «subiendo» y cuenta la cuota', async () => {
  const db = baseConDocente();
  const r = await pedir(db);

  assert.strictEqual(r.reintento, false);
  assert.deepStrictEqual(r.rutas, [`aportes/ana/${ID}/video`]);
  const a = db.datos.aportes[ID];
  assert.strictEqual(a.estado, 'subiendo');
  assert.strictEqual(a.docenteNombre, 'Prof. Ana Q.');
  assert.strictEqual(a.subidaVenceMs, AHORA + 60 * 60 * 1000);
  assert.strictEqual(db.datos.aportes_privado[ID].hash, HASH);
  assert.deepStrictEqual(db.datos.aportes_hash[HASH], { aporteId: ID });
  assert.strictEqual(db.datos.aportes_docente.ana.subidasHoy, 1);
  assert.strictEqual(db.datos.aportes_docente.ana.pendientes, 1);
  assert.strictEqual(db.datos.aportes_global[diaLima(AHORA)].subidas, 1);
});

test('pedir dos veces el mismo aporte: reintento, sin gastar otra cuota', async () => {
  const db = baseConDocente();
  await pedir(db);
  const otra = await pedir(db, {}, { ahoraMs: AHORA + 1000 });
  assert.strictEqual(otra.reintento, true);
  assert.strictEqual(db.datos.aportes_docente.ana.subidasHoy, 1);
});

test('pedir: el mismo archivo con otro id es un duplicado', async () => {
  const db = baseConDocente();
  await pedir(db);
  await assert.rejects(
    pedir(db, { aporteId: ID2 }, { ahoraMs: AHORA + 120_000 }),
    (e) => e.code === 'already-exists',
  );
});

test('pedir: quién puede subir', async () => {
  await assert.rejects(
    pedirSubida({ db: firestoreFalso({}), uid: 'alumno', esAdmin: false, datos: video(), config: CONFIG, ahoraMs: AHORA, marca }),
    (e) => e.code === 'permission-denied',
  );
  const apagado = normalizarConfiguracion({ activo: false });
  await assert.rejects(
    pedir(baseConDocente(), {}, { config: apagado }),
    (e) => e.code === 'unavailable',
  );
  // Con «Solo administradores», el docente aprobado igual sube (lo que no
  // puede es ver el scroll).
  const soloAdmin = normalizarConfiguracion({ activo: true, soloAdmin: true });
  const delDocente = await pedir(baseConDocente(), {}, { config: soloAdmin });
  assert.strictEqual(delDocente.reintento, false);
  // El admin sube aunque no tenga documento de docente.
  const r = await pedirSubida({
    db: firestoreFalso({}), uid: 'jefe', esAdmin: true, datos: video(), config: soloAdmin, ahoraMs: AHORA, marca,
  });
  assert.strictEqual(r.reintento, false);
});

test('confirmar: con el archivo bien, pasa a «pendiente»', async () => {
  const db = baseConDocente();
  await pedir(db);
  const bucket = bucketFalso({
    [`aportes/ana/${ID}/video`]: { size: '41000000', contentType: 'video/mp4' },
  });
  const r = await confirmarSubida({ db, bucket, uid: 'ana', aporteId: ID, config: CONFIG, ahoraMs: AHORA + 5000, marca });

  assert.deepStrictEqual(r, { estado: 'pendiente' });
  assert.strictEqual(db.datos.aportes[ID].estado, 'pendiente');
  assert.strictEqual(db.datos.aportes[ID].bytes, 41_000_000);
  // Confirmar otra vez no cambia nada.
  const otra = await confirmarSubida({ db, bucket, uid: 'ana', aporteId: ID, config: CONFIG, ahoraMs: AHORA + 9000, marca });
  assert.deepStrictEqual(otra, { estado: 'pendiente' });
});

test('confirmar: si falta el archivo, espera; si es de otro, no lo encuentra', async () => {
  const db = baseConDocente();
  await pedir(db);
  await assert.rejects(
    confirmarSubida({ db, bucket: bucketFalso({}), uid: 'ana', aporteId: ID, config: CONFIG, ahoraMs: AHORA, marca }),
    (e) => e.code === 'failed-precondition',
  );
  await assert.rejects(
    confirmarSubida({ db, bucket: bucketFalso({}), uid: 'otro', aporteId: ID, config: CONFIG, ahoraMs: AHORA, marca }),
    (e) => e.code === 'not-found',
  );
});

test('confirmar: el peso real manda; si se pasa, se descarta y libera la huella', async () => {
  const db = baseConDocente();
  await pedir(db);
  const bucket = bucketFalso({
    [`aportes/ana/${ID}/video`]: { size: '400000000', contentType: 'video/mp4' },
  });
  await assert.rejects(
    confirmarSubida({ db, bucket, uid: 'ana', aporteId: ID, config: CONFIG, ahoraMs: AHORA, marca }),
    (e) => e.code === 'invalid-argument',
  );
  assert.strictEqual(db.datos.aportes[ID].estado, 'descartada');
  assert.strictEqual(db.datos.aportes[ID].motivoCodigo, 'peso');
  assert.strictEqual(db.datos.aportes_hash[HASH], undefined);
  assert.strictEqual(db.datos.aportes_docente.ana.pendientes, 0);

  // El mismo archivo (otra huella real) se puede volver a intentar.
  const r = await pedir(db, { aporteId: ID2, hash: HASH2 }, { ahoraMs: AHORA + 120_000 });
  assert.strictEqual(r.reintento, false);
});

test('confirmar: un PDF que no es PDF no pasa', async () => {
  const db = baseConDocente();
  await pedir(db, { tipo: 'pdf', bytes: 1_000_000, duracionSeg: undefined });
  const bucket = bucketFalso({
    [`aportes/ana/${ID}/documento`]: { size: '1000000', contentType: 'image/png' },
  });
  await assert.rejects(
    confirmarSubida({ db, bucket, uid: 'ana', aporteId: ID, config: CONFIG, ahoraMs: AHORA, marca }),
    /tipo de archivo/,
  );
});
