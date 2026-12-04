'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const { normalizarConfiguracion } = require('../src/aportes/configuracion');
const { marcar, pedirTema, idPedido } = require('../src/aportes/interaccion');

const ID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const AHORA = Date.UTC(2026, 11, 4, 15, 0, 0);
const TODOS = normalizarConfiguracion({ activo: true, soloAdmin: false, porcentaje: 100 });

function base(estado = 'aprobada') {
  return firestoreFalso({
    aportes: { [ID]: { estado, docenteUid: 'ana', meGusta: 4, guardados: 0 } },
  });
}

const hacer = (db, datos, { uid = 'beto', esAdmin = false, config = TODOS } = {}) =>
  marcar({ db, uid, esAdmin, datos, config, ahoraMs: AHORA, marca: (ms) => ms });

test('me gusta: suma una vez por alumno y se puede quitar', async () => {
  const db = base();
  assert.deepStrictEqual(await hacer(db, { aporteId: ID, cual: 'meGusta', valor: true }), {
    meGusta: true,
    cuenta: 5,
  });
  // Repetir no vuelve a sumar.
  await hacer(db, { aporteId: ID, cual: 'meGusta', valor: true });
  assert.strictEqual(db.datos.aportes[ID].meGusta, 5);
  assert.strictEqual(db.datos.aportes_marcas[`beto_${ID}`].meGusta, true);

  await hacer(db, { aporteId: ID, cual: 'meGusta', valor: false });
  assert.strictEqual(db.datos.aportes[ID].meGusta, 4);
});

test('guardar anota cuándo, para «Mis guardados»', async () => {
  const db = base();
  await hacer(db, { aporteId: ID, cual: 'guardado', valor: true });
  const m = db.datos.aportes_marcas[`beto_${ID}`];
  assert.strictEqual(m.guardado, true);
  assert.strictEqual(m.guardadoEn, AHORA);
  assert.strictEqual(m.uid, 'beto');
  assert.strictEqual(db.datos.aportes[ID].guardados, 1);

  await hacer(db, { aporteId: ID, cual: 'guardado', valor: false });
  assert.strictEqual(db.datos.aportes_marcas[`beto_${ID}`].guardadoEn, null);
  assert.strictEqual(db.datos.aportes[ID].guardados, 0);
});

test('solo aportes publicados y solo si Aportes está encendido para él', async () => {
  await assert.rejects(
    hacer(base('oculta'), { aporteId: ID, cual: 'meGusta', valor: true }),
    (e) => e.code === 'not-found',
  );
  const apagado = normalizarConfiguracion({ activo: true, soloAdmin: true });
  await assert.rejects(
    hacer(base(), { aporteId: ID, cual: 'meGusta', valor: true }, { config: apagado }),
    (e) => e.code === 'failed-precondition',
  );
  // El administrador sí, aunque esté solo para administradores.
  await hacer(base(), { aporteId: ID, cual: 'meGusta', valor: true }, { config: apagado, esAdmin: true });
  await assert.rejects(
    hacer(base(), { aporteId: ID, cual: 'compartir', valor: true }),
    (e) => e.code === 'invalid-argument',
  );
});

test('pedir tema: cada alumno cuenta una vez', async () => {
  const db = firestoreFalso({});
  const pedir = (uid) => pedirTema({
    db, uid, esAdmin: false, datos: { curso: ' Aritmética ', tema: 'Regla de tres' },
    config: TODOS, ahoraMs: AHORA, marca: (ms) => ms,
  });
  assert.deepStrictEqual(await pedir('beto'), { nuevo: true, pedidos: 1 });
  assert.deepStrictEqual(await pedir('beto'), { nuevo: false, pedidos: 1 });
  assert.deepStrictEqual(await pedir('carla'), { nuevo: true, pedidos: 2 });

  const id = idPedido('Aritmética', 'Regla de tres');
  assert.deepStrictEqual(
    { curso: db.datos.aportes_pedidos[id].curso, pedidos: db.datos.aportes_pedidos[id].pedidos },
    { curso: 'Aritmética', pedidos: 2 },
  );
  await assert.rejects(
    pedirTema({ db, uid: 'x', esAdmin: false, datos: { curso: 'A', tema: '' }, config: TODOS, ahoraMs: AHORA, marca: (ms) => ms }),
    (e) => e.code === 'invalid-argument',
  );
});
