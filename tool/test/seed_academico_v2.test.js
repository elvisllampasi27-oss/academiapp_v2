'use strict';

const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');

const {
  generarSecuencia,
  generarCalendario,
  calcularTemasAPublicar,
  diaAcademicoEn,
  analizarExistentes,
  documentoCurriculo,
  documentoPublicaciones,
  documentosVersionNueva,
  leerArgumentos,
} = require('../seed_academico_v2');

const curriculo = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'curriculo_v1.json'), 'utf8'),
);
const secuencia = generarSecuencia(curriculo.cursos, curriculo.temas);

test('el curriculo tiene 6 areas, 17 cursos y 205 temas', () => {
  assert.strictEqual(curriculo.areas.length, 6);
  assert.strictEqual(curriculo.cursos.length, 17);
  assert.strictEqual(curriculo.temas.length, 205);
  assert.strictEqual(secuencia.length, 205);
});

test('todo tema apunta a un curso y todo curso a un area', () => {
  const cursos = new Set(curriculo.cursos.map((c) => c.id));
  const areas = new Set(curriculo.areas.map((a) => a.id));
  for (const t of curriculo.temas) assert.ok(cursos.has(t.cursoId), t.id);
  for (const c of curriculo.cursos) assert.ok(areas.has(c.areaId), c.id);
});

test('la secuencia va por rondas', () => {
  assert.deepStrictEqual(
    secuencia.slice(0, 3).map((t) => t.id),
    ['razonamiento_verbal-01', 'lenguaje-01', 'literatura-01'],
  );
  assert.strictEqual(secuencia[16].id, 'razonamiento_matematico-01');
  assert.strictEqual(secuencia[17].id, 'razonamiento_verbal-02');
  // Ronda 13: solo Anatomia tiene tema 13.
  assert.strictEqual(secuencia[204].id, 'anatomia-13');
});

test('inicio viernes 23/10/2026: domingo no consume dia; jueves 29 es Dia 6', () => {
  const calendario = generarCalendario(secuencia, '2026-10-23');
  assert.strictEqual(calendario.length, 73);
  assert.strictEqual(calendario[0].fecha, '2026-10-23');
  assert.strictEqual(calendario[1].fecha, '2026-10-24');
  assert.strictEqual(calendario[1].temas.length, 2);
  assert.strictEqual(calendario[2].fecha, '2026-10-26');
  assert.strictEqual(diaAcademicoEn(calendario, '2026-10-29'), 6);
  assert.deepStrictEqual(
    calendario[5].temas.map((t) => t.id),
    ['geografia-01', 'formacion_civica-01', 'razonamiento_matematico-01'],
  );
  assert.strictEqual(diaAcademicoEn(calendario, '2026-10-22'), 0);
});

test('publicar hasta el dia 8 desde 23/10 son 22 temas', () => {
  const dias = calcularTemasAPublicar(secuencia, '2026-10-23', 8);
  assert.strictEqual(dias.length, 8);
  assert.strictEqual(dias.flatMap((d) => d.temas).length, 22);
});

test('borra solo temporales conocidos y respeta lenguaje/fisica', () => {
  const estado = {
    cursos: new Map([
      ['matematica', { activo: true }],
      ['fisica', { activo: true }],
      ['lenguaje', { activo: true }],
    ]),
    temas: new Map([
      ['matrices', { cursoId: 'matematica', activo: true }],
      ['cinematica', { cursoId: 'fisica', activo: true }],
      ['oraciones', { cursoId: 'lenguaje', activo: true }],
    ]),
    publicaciones: new Map([
      ['publicacion-matrices', { temaId: 'matrices' }],
      ['version-1__lenguaje-01', { temaId: 'lenguaje-01' }],
    ]),
  };
  const { borrar, desconocidos } = analizarExistentes(estado, curriculo);
  assert.deepStrictEqual(borrar.cursos, ['matematica']);
  assert.deepStrictEqual(borrar.temas.sort(), ['cinematica', 'matrices', 'oraciones']);
  assert.deepStrictEqual(borrar.publicaciones, ['publicacion-matrices']);
  assert.deepStrictEqual(desconocidos, []);
});

test('detecta documentos activos desconocidos y no los borra', () => {
  const estado = {
    cursos: new Map([['quimica_extra', { activo: true }]]),
    temas: new Map([['tema-nuevo', { cursoId: 'quimica', activo: true }]]),
    publicaciones: new Map(),
  };
  const { borrar, desconocidos } = analizarExistentes(estado, curriculo);
  assert.deepStrictEqual(borrar.cursos, []);
  assert.deepStrictEqual(borrar.temas, []);
  assert.deepStrictEqual(desconocidos, ['cursos/quimica_extra', 'temas/tema-nuevo']);
});

test('el curriculo cabe en un documento y conserva todo', () => {
  const doc = documentoCurriculo(curriculo, 'version-1');
  assert.strictEqual(doc.cursos.length, 17);
  assert.strictEqual(doc.temas.length, 205);
  assert.strictEqual(doc.areas.length, 6);
  // Muy por debajo del límite de 1 MiB de Firestore.
  assert.ok(Buffer.byteLength(JSON.stringify(doc)) < 200 * 1024);
});

test('el resumen de publicaciones no repite temas', () => {
  const doc = documentoPublicaciones('version-1', ['b', 'a', 'b']);
  assert.deepStrictEqual(doc.temas, ['a', 'b']);
});

test('proyecto nuevo: la versión nace en preparación, con los campos del panel', () => {
  const { version, plan } = documentosVersionNueva('version-1', {
    nombre: 'Ciclo 2027-I', codigo: '2027-I', apertura: '2026-12-07',
  });
  assert.deepStrictEqual(Object.keys(version).sort(), ['codigo', 'estado', 'fechaApertura', 'fechaCorte', 'nombre']);
  assert.strictEqual(version.estado, 'preparacion');
  assert.strictEqual(version.fechaCorte, null);
  // Medianoche de Lima = 05:00 UTC.
  assert.strictEqual(version.fechaApertura.toISOString(), '2026-12-07T05:00:00.000Z');
  assert.deepStrictEqual(plan, { versionId: 'version-1', nombre: 'Plan Ciclo 2027-I', activo: true });
});

test('proyecto nuevo: fechas mal escritas se rechazan', () => {
  for (const apertura of ['07/12/2026', '2026-13-01', '2026-02-30', '']) {
    assert.throws(() => documentosVersionNueva('version-1', { nombre: 'C', codigo: 'C', apertura }));
  }
});

test('argumentos para crear la versión', () => {
  const args = leerArgumentos(['--crear-version', '--nombre', 'Ciclo 1', '--codigo', 'C1', '--apertura', '2026-12-07']);
  assert.strictEqual(args.crearVersion, true);
  assert.strictEqual(args.nombre, 'Ciclo 1');
  assert.strictEqual(args.codigo, 'C1');
  assert.strictEqual(args.apertura, '2026-12-07');
  assert.strictEqual(args.apply, false);
});
