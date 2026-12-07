'use strict';

const test = require('node:test');
const assert = require('node:assert');

const { leerLcov, capa, modulo, resumir, markdown } = require('../cobertura');

const LCOV = [
  'SF:lib\\features\\academic\\domain\\tema.dart',
  'DA:1,1',
  'LF:10',
  'LH:9',
  'end_of_record',
  'SF:lib/features/academic/presentation/tema_page.dart',
  'LF:20',
  'LH:15',
  'end_of_record',
  'SF:lib/features/academic/infrastructure/repositorio_temas.dart',
  'LF:10',
  'LH:2',
  'end_of_record',
  'SF:lib/admin/panel.dart',
  'LF:40',
  'LH:30',
  'end_of_record',
  'SF:lib/firebase_options.dart',
  'LF:20',
  'LH:0',
  'end_of_record',
  '',
].join('\n');

test('leerLcov: lee cada archivo y normaliza las barras de Windows', () => {
  const a = leerLcov(LCOV);
  assert.strictEqual(a.length, 5);
  assert.deepStrictEqual(a[0], {
    archivo: 'lib/features/academic/domain/tema.dart',
    lineas: 10,
    cubiertas: 9,
  });
});

test('capa: clasifica según la arquitectura en capas', () => {
  assert.strictEqual(capa('lib/features/x/domain/a.dart'), 'Dominio');
  assert.strictEqual(capa('lib/features/x/infrastructure/a.dart'), 'Infraestructura');
  assert.strictEqual(capa('lib/features/x/presentation/a.dart'), 'Presentación');
  assert.strictEqual(capa('lib/app/app.dart'), 'Presentación');
  assert.strictEqual(capa('lib/admin/panel.dart'), 'Panel de control');
  assert.strictEqual(capa('lib/core/tema.dart'), 'Núcleo y otros');
});

test('modulo: carpeta de features o primera carpeta de lib', () => {
  assert.strictEqual(modulo('lib/features/exams/domain/a.dart'), 'exams');
  assert.strictEqual(modulo('lib/admin/aportes/a.dart'), 'admin');
  assert.strictEqual(modulo('lib/firebase_options.dart'), 'firebase_options.dart');
});

test('resumir: total y grupos ordenados por tamaño', () => {
  const r = resumir(LCOV);
  assert.strictEqual(r.archivos, 5);
  assert.strictEqual(r.lineas, 100);
  assert.strictEqual(r.cubiertas, 56);
  assert.strictEqual(r.porcentaje, 56);
  assert.strictEqual(r.capas[0].nombre, 'Panel de control');
  const dominio = r.capas.find((c) => c.nombre === 'Dominio');
  assert.deepStrictEqual(dominio, { nombre: 'Dominio', lineas: 10, cubiertas: 9 });
  assert.strictEqual(r.modulos.find((m) => m.nombre === 'academic').lineas, 40);
});

test('markdown: título con el porcentaje y una fila por capa', () => {
  const md = markdown(resumir(LCOV));
  assert.match(md, /Cobertura de la app: 56\.0 %/);
  assert.match(md, /\| Dominio \| 10 \| 9 \| 90\.0 % \|/);
});

test('resumir: lcov vacío da 0 % sin dividir entre cero', () => {
  const r = resumir('');
  assert.strictEqual(r.archivos, 0);
  assert.strictEqual(r.porcentaje, 0);
});
