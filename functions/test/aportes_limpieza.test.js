'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const { limpiarVencidas } = require('../src/aportes/limpieza');

const AHORA = Date.UTC(2026, 11, 4, 15, 0, 0);
const HORA = 60 * 60 * 1000;

test('descarta solo las subidas vencidas y libera su lugar', async () => {
  const db = firestoreFalso({
    aportes: {
      vieja: { estado: 'subiendo', docenteUid: 'ana', subidaVenceMs: AHORA - 1 },
      nueva: { estado: 'subiendo', docenteUid: 'ana', subidaVenceMs: AHORA + HORA },
      lista: { estado: 'pendiente', docenteUid: 'ana', subidaVenceMs: AHORA - HORA },
    },
    aportes_privado: { vieja: { hash: 'h1', historial: [] } },
    aportes_hash: { h1: { aporteId: 'vieja' } },
    aportes_docente: { ana: { pendientes: 3 } },
  });
  const borrados = [];
  const bucket = { deleteFiles: async ({ prefix }) => { borrados.push(prefix); } };

  const n = await limpiarVencidas({ db, bucket, ahoraMs: AHORA, marca: (ms) => ms });

  assert.strictEqual(n, 1);
  assert.strictEqual(db.datos.aportes.vieja.estado, 'descartada');
  assert.strictEqual(db.datos.aportes.vieja.motivoCodigo, 'vencida');
  assert.strictEqual(db.datos.aportes.nueva.estado, 'subiendo');
  assert.strictEqual(db.datos.aportes.lista.estado, 'pendiente');
  assert.strictEqual(db.datos.aportes_docente.ana.pendientes, 2);
  assert.strictEqual(db.datos.aportes_hash.h1, undefined);
  assert.deepStrictEqual(borrados, ['aportes/ana/vieja/']);
});

test('si Storage falla, el aporte igual queda descartado', async () => {
  const db = firestoreFalso({
    aportes: { vieja: { estado: 'subiendo', docenteUid: 'ana', subidaVenceMs: AHORA - 1 } },
  });
  const bucket = { deleteFiles: async () => { throw new Error('sin red'); } };
  assert.strictEqual(await limpiarVencidas({ db, bucket, ahoraMs: AHORA, marca: (ms) => ms }), 1);
  assert.strictEqual(db.datos.aportes.vieja.estado, 'descartada');
});
