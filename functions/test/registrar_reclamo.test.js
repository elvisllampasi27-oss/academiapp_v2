'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const {
  registrar, validarHoja, fechaLimite, numeroHoja, constancia, enviarConGmail,
} = require('../src/reclamos/registrar_reclamo');

// Viernes 4 de diciembre de 2026, 10:00 en Lima.
const AHORA = Date.UTC(2026, 11, 4, 15, 0);

function hoja(cambios = {}) {
  return {
    tipo: 'reclamo',
    nombre: 'Ana Quispe Rojas',
    tipoDocumento: 'DNI',
    documento: '12345678',
    domicilio: 'Jr. Lima 123, Huamanga',
    telefono: '966 111 222',
    correo: 'Ana@Correo.pe',
    bien: 'servicio',
    descripcion: 'Premium por 90 días',
    monto: '29',
    detalle: 'Pagué Premium y no se activó en mi cuenta.',
    pedido: 'Que se active o me devuelvan el dinero.',
    aceptaPrivacidad: true,
    ...cambios,
  };
}

function entorno(inicial = {}, enviar = async () => true) {
  const db = firestoreFalso(inicial);
  const enviados = [];
  return {
    db,
    enviados,
    deps: {
      db,
      ahoraMs: AHORA,
      ip: '1.2.3.4',
      enviarCorreo: async (m) => {
        enviados.push(m);
        return enviar(m);
      },
    },
  };
}

async function rechaza(promesa, codigo) {
  await assert.rejects(promesa, (e) => e.code === codigo);
}

test('valida la hoja y normaliza correo, documento y monto', () => {
  const h = validarHoja(hoja());
  assert.equal(h.correo, 'ana@correo.pe');
  assert.equal(h.monto, 29);
  assert.equal(h.menor, false);
  assert.equal(h.apoderado, null);
  for (const malo of [
    { tipo: 'sugerencia' }, { nombre: 'A' }, { documento: '1234' }, { tipoDocumento: 'DNI', documento: 'ABC12345' },
    { correo: 'sin-arroba' }, { detalle: 'corto' }, { pedido: '' }, { aceptaPrivacidad: false },
    { monto: '-5' }, { monto: 'mucho' }, { menor: true }, { bien: 'otro' },
  ]) {
    assert.throws(() => validarHoja(hoja(malo)), (e) => e.code === 'invalid-argument', JSON.stringify(malo));
  }
  assert.equal(validarHoja(hoja({ menor: true, apoderado: 'Rosa Rojas' })).apoderado, 'Rosa Rojas');
  assert.equal(validarHoja(hoja({ tipoDocumento: 'CE', documento: 'x0012345' })).documento, 'X0012345');
  assert.equal(validarHoja(hoja({ monto: '' })).monto, null);
});

test('plazo: 15 días hábiles desde el día siguiente, sin sábados ni domingos', () => {
  // Viernes 4 dic → lunes 7 es el día 1 → viernes 25 dic es el día 15.
  assert.equal(fechaLimite(AHORA), '2026-12-25');
  // A las 23:30 de Lima del viernes sigue siendo viernes.
  assert.equal(fechaLimite(Date.UTC(2026, 11, 5, 4, 30)), '2026-12-25');
  assert.equal(numeroHoja('2026', 7), 'LR-2026-000007');
});

test('registra con número correlativo y envía la constancia', async () => {
  const e = entorno({ contadores: { reclamos_2026: { ultimo: 41 } } });
  const r = await registrar({ data: hoja() }, e.deps);
  assert.equal(r.numero, 'LR-2026-000042');
  assert.equal(r.fecha, '2026-12-04');
  assert.equal(r.respuestaHasta, '2026-12-25');
  assert.equal(r.correoEnviado, true);
  const guardado = e.db.datos.reclamos['LR-2026-000042'];
  assert.equal(guardado.estado, 'pendiente');
  assert.equal(guardado.correo, 'ana@correo.pe');
  assert.equal(guardado.correoEnviado, true);
  assert.equal(e.db.datos.contadores.reclamos_2026.ultimo, 42);
  assert.equal(e.enviados[0].para, 'ana@correo.pe');
  assert.match(e.enviados[0].cuerpo, /LR-2026-000042/);
  assert.match(e.enviados[0].cuerpo, /INDECOPI/);
});

test('el primero del año empieza en 1', async () => {
  const e = entorno();
  const r = await registrar({ data: hoja({ tipo: 'queja' }) }, e.deps);
  assert.equal(r.numero, 'LR-2026-000001');
  assert.match(e.enviados[0].asunto, /queja/);
});

test('si el correo falla o está pendiente, la hoja queda guardada igual', async () => {
  const sinClave = entorno({}, async () => false);
  const r1 = await registrar({ data: hoja() }, sinClave.deps);
  assert.equal(r1.correoEnviado, false);
  assert.equal(sinClave.db.datos.reclamos[r1.numero].correoEnviado, false);

  const caido = entorno({}, async () => {
    throw new Error('smtp caído');
  });
  const r2 = await registrar({ data: hoja() }, caido.deps);
  assert.equal(r2.correoEnviado, false);
  assert.ok(caido.db.datos.reclamos[r2.numero]);
});

test('robots y abuso: campo trampa y 5 hojas por hora', async () => {
  const e = entorno();
  await rechaza(registrar({ data: hoja({ sitio: 'http://spam' }) }, e.deps), 'invalid-argument');
  assert.equal(e.db.datos.reclamos, undefined);
  for (let i = 0; i < 5; i++) await registrar({ data: hoja() }, e.deps);
  await rechaza(registrar({ data: hoja() }, e.deps), 'resource-exhausted');
  // Otra conexión sí puede, y a la hora siguiente también.
  await registrar({ data: hoja() }, { ...e.deps, ip: '5.6.7.8' });
  await registrar({ data: hoja() }, { ...e.deps, ahoraMs: AHORA + 60 * 60 * 1000 });
  assert.equal(Object.keys(e.db.datos.reclamos).length, 7);
});

test('la constancia lleva proveedor, datos y leyendas', () => {
  const texto = constancia('LR-2026-000001', validarHoja(hoja({ menor: true, apoderado: 'Rosa Rojas' })), '2026-12-04', '2026-12-25');
  for (const parte of ['RUC 10705212631', 'Ana Quispe Rojas', 'Rosa Rojas', 'S/ 29.00', '2026-12-25', 'Reclamo']) {
    assert.ok(texto.includes(parte), parte);
  }
});

test('sin contraseña de aplicación real no se intenta enviar', async () => {
  assert.equal(await enviarConGmail('pendiente')({ para: 'a@b.pe', asunto: 'x', cuerpo: 'y' }), false);
  assert.equal(await enviarConGmail('')({ para: 'a@b.pe', asunto: 'x', cuerpo: 'y' }), false);
});
