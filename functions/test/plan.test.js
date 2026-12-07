'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { esPremium, limiteTutor, CONFIGURACION_POR_DEFECTO } = require('../src/comun/plan');

const fecha = (ms) => ({ toMillis: () => ms });

test('premium vigente solo si premiumHasta es futuro', () => {
  assert.strictEqual(esPremium({ premiumHasta: fecha(2000) }, 1000), true);
  assert.strictEqual(esPremium({ premiumHasta: fecha(500) }, 1000), false);
  assert.strictEqual(esPremium({}, 1000), false);
  assert.strictEqual(esPremium(null, 1000), false);
});

test('límite del tutor según el plan', () => {
  assert.strictEqual(limiteTutor(CONFIGURACION_POR_DEFECTO, false), 3);
  assert.strictEqual(limiteTutor(CONFIGURACION_POR_DEFECTO, true), 20);
  assert.strictEqual(limiteTutor({ tutorGratis: 'x' }, false), 0);
});

// specs/014 (RF-014-4): config/academia se lee una vez por minuto por instancia.
const { leerConfiguracion } = require('../src/comun/plan');

function dbFalsa(datos) {
  const db = {
    lecturas: 0,
    datos,
    collection: (c) => ({
      doc: (id) => ({
        get: async () => {
          assert.strictEqual(`${c}/${id}`, 'config/academia');
          db.lecturas++;
          return { exists: db.datos !== null, data: () => db.datos };
        },
      }),
    }),
  };
  return db;
}

test('configuración: completa con los valores por defecto', async () => {
  const db = dbFalsa({ precio: 35 });
  const c = await leerConfiguracion(db, 0);
  assert.strictEqual(c.precio, 35);
  assert.strictEqual(c.diasPremium, 90);
  assert.deepStrictEqual(await leerConfiguracion(dbFalsa(null), 0), { ...CONFIGURACION_POR_DEFECTO });
});

test('configuración: dentro de 60 s no vuelve a leer Firestore', async () => {
  const db = dbFalsa({ precio: 29 });
  await leerConfiguracion(db, 1000);
  db.datos = { precio: 40 };
  const c = await leerConfiguracion(db, 1000 + 59_999);
  assert.strictEqual(db.lecturas, 1);
  assert.strictEqual(c.precio, 29);
});

test('configuración: pasado el minuto lee el cambio del panel', async () => {
  const db = dbFalsa({ precio: 29 });
  await leerConfiguracion(db, 1000);
  db.datos = { precio: 40 };
  const c = await leerConfiguracion(db, 1000 + 60_000);
  assert.strictEqual(db.lecturas, 2);
  assert.strictEqual(c.precio, 40);
});

test('configuración: cada base tiene su propia copia', async () => {
  const a = dbFalsa({ precio: 10 });
  const b = dbFalsa({ precio: 20 });
  assert.strictEqual((await leerConfiguracion(a, 0)).precio, 10);
  assert.strictEqual((await leerConfiguracion(b, 0)).precio, 20);
});
