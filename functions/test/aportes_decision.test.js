'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const { normalizarConfiguracion } = require('../src/aportes/configuracion');
const { reputacion, decidir } = require('../src/aportes/decision');

const ID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const AHORA = Date.UTC(2026, 11, 4, 15, 0, 0);
const CONFIG = normalizarConfiguracion({ activo: true });
const ADMIN = { uid: 'jefe', correo: 'jefe@sinchi.pe' };

function base(estado, docente = { pendientes: 1 }) {
  return firestoreFalso({
    aportes: {
      [ID]: { estado, docenteUid: 'ana', docenteNombre: 'Prof. Ana Q.', titulo: 'Regla de tres' },
    },
    aportes_privado: { [ID]: { hash: 'h', historial: [{ a: 'pendiente', ms: 1 }] } },
    aportes_docente: { ana: docente },
  });
}

const hacer = (db, accion, motivo) => decidir({
  db, admin: ADMIN, aporteId: ID, accion, motivo, config: CONFIG, ahoraMs: AHORA, marca: (ms) => ms,
});

test('aprobar: publica, libera el pendiente y anota en el registro', async () => {
  const db = base('pendiente');
  assert.deepStrictEqual(await hacer(db, 'aprobar'), { estado: 'aprobada' });

  const a = db.datos.aportes[ID];
  assert.strictEqual(a.estado, 'aprobada');
  assert.strictEqual(a.aprobadoEn, AHORA);
  assert.strictEqual(a.motivoTexto, null);
  assert.strictEqual(db.datos.aportes_docente.ana.pendientes, 0);
  assert.deepStrictEqual(db.datos.aportes_docente.ana.ultimosResultados, ['aprobada']);
  const [registro] = Object.values(db.datos.registro_admin);
  assert.strictEqual(registro.tipo, 'aporte');
  assert.strictEqual(registro.adminUid, 'jefe');
  assert.match(registro.descripcion, /Publicó el aporte "Regla de tres" de Prof\. Ana Q\./);
  assert.strictEqual(db.datos.aportes_privado[ID].historial.at(-1).a, 'aprobada');
});

test('rechazar: pide motivo y lo deja para el docente', async () => {
  await assert.rejects(hacer(base('pendiente'), 'rechazar', ''), (e) => e.code === 'invalid-argument');
  const db = base('pendiente');
  await hacer(db, 'rechazar', '  El audio no se entiende.  ');
  assert.strictEqual(db.datos.aportes[ID].estado, 'rechazada');
  assert.strictEqual(db.datos.aportes[ID].motivoTexto, 'El audio no se entiende.');
  assert.strictEqual(db.datos.aportes_docente.ana.pendientes, 0);
});

test('ocultar, volver a publicar y reabrir', async () => {
  const publicado = base('aprobada', { pendientes: 0 });
  await hacer(publicado, 'ocultar', 'Lo reportaron varios alumnos.');
  assert.strictEqual(publicado.datos.aportes[ID].estado, 'oculta');
  await hacer(publicado, 'aprobar');
  assert.strictEqual(publicado.datos.aportes[ID].estado, 'aprobada');
  // Volver a publicar no cuenta otra vez para la reputación.
  assert.strictEqual(publicado.datos.aportes_docente.ana.ultimosResultados, undefined);

  const rechazado = base('rechazada', { pendientes: 0 });
  await hacer(rechazado, 'reabrir');
  assert.strictEqual(rechazado.datos.aportes[ID].estado, 'pendiente');
  assert.strictEqual(rechazado.datos.aportes_docente.ana.pendientes, 1);
});

test('pasos que no existen se rechazan', async () => {
  for (const [estado, accion] of [
    ['subiendo', 'aprobar'],
    ['aprobada', 'rechazar'],
    ['pendiente', 'ocultar'],
    ['descartada', 'reabrir'],
  ]) {
    await assert.rejects(
      hacer(base(estado), accion, 'Un motivo cualquiera'),
      (e) => e.code === 'failed-precondition',
      `${estado} → ${accion}`,
    );
  }
  await assert.rejects(hacer(base('pendiente'), 'borrar'), (e) => e.code === 'invalid-argument');
});

test('reputación: 7 rechazos de los últimos 10 ponen la bandera', () => {
  const nueve = ['rechazada', 'rechazada', 'rechazada', 'rechazada', 'rechazada', 'rechazada',
    'aprobada', 'aprobada', 'aprobada'];
  assert.strictEqual(reputacion(nueve, 'aprobada', CONFIG).conBandera, false);
  const r = reputacion(nueve, 'rechazada', CONFIG);
  assert.strictEqual(r.conBandera, true);
  assert.strictEqual(r.ultimosResultados.length, 10);
  // Solo guarda los últimos 10.
  assert.strictEqual(reputacion([...nueve, 'aprobada', 'aprobada'], 'aprobada', CONFIG).ultimosResultados.length, 10);
});

test('con bandera: el docente queda marcado al séptimo rechazo', async () => {
  const previos = Array(6).fill('rechazada');
  const db = base('pendiente', { pendientes: 1, ultimosResultados: previos });
  await hacer(db, 'rechazar', 'Copiado de otra academia.');
  assert.strictEqual(db.datos.aportes_docente.ana.bandera, true);
});
