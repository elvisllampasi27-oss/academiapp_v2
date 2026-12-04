'use strict';

const test = require('node:test');
const assert = require('node:assert');
const { PDFDocument } = require('pdf-lib');
const { firestoreFalso } = require('./apoyo/firestore_falso');
const { textoMarca, armarDescarga, prepararDescarga } = require('../src/aportes/marca_agua');

// Un PNG de 1×1 (lo más chico que se puede incrustar).
const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  'base64',
);
const ID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';

async function pdfDe(paginas) {
  const doc = await PDFDocument.create();
  for (let i = 0; i < paginas; i++) doc.addPage([595, 842]);
  return Buffer.from(await doc.save());
}

function bucketFalso(archivos) {
  const guardados = {};
  return {
    guardados,
    file: (ruta) => ({
      download: async () => {
        if (!archivos[ruta]) throw new Error(`No existe ${ruta}`);
        return [archivos[ruta].bytes];
      },
      getMetadata: async () => [{ contentType: archivos[ruta]?.tipo }],
      save: async (bytes, opciones) => {
        guardados[ruta] = { bytes, opciones };
      },
    }),
  };
}

test('el texto de la marca no lleva tildes ni símbolos raros', () => {
  assert.strictEqual(textoMarca('Prof. Ána Quispe ✓'), 'Sinchi - Prof. Ana Quispe');
  assert.strictEqual(textoMarca(''), 'Sinchi - Docente');
});

test('un PDF conserva sus páginas', async () => {
  const pdf = await armarDescarga({
    tipo: 'pdf',
    archivos: [{ bytes: await pdfDe(3), tipo: 'application/pdf' }],
    docenteNombre: 'Prof. Ana Q.',
  });
  assert.strictEqual((await PDFDocument.load(pdf)).getPageCount(), 3);
});

test('las fotos JPG o PNG se vuelven una página cada una; las demás se saltan', async () => {
  const pdf = await armarDescarga({
    tipo: 'fotos',
    archivos: [
      { bytes: PNG, tipo: 'image/png' },
      { bytes: PNG, tipo: 'image/webp' },
      { bytes: PNG, tipo: 'image/png' },
    ],
    docenteNombre: 'Ana',
  });
  assert.strictEqual((await PDFDocument.load(pdf)).getPageCount(), 2);
  assert.strictEqual(
    await armarDescarga({ tipo: 'fotos', archivos: [{ bytes: PNG, tipo: 'image/heic' }] }),
    null,
  );
});

test('al publicar fotos se guarda descarga.pdf y se avisa en el aporte', async () => {
  const db = firestoreFalso({
    aportes: { [ID]: { estado: 'aprobada', tipo: 'fotos', docenteUid: 'ana', docenteNombre: 'Ana' } },
    aportes_privado: { [ID]: { rutas: [`aportes/ana/${ID}/foto-1`] } },
  });
  const bucket = bucketFalso({ [`aportes/ana/${ID}/foto-1`]: { bytes: PNG, tipo: 'image/png' } });
  const r = await prepararDescarga({
    db,
    bucket,
    aporteId: ID,
    antes: { estado: 'pendiente' },
    despues: db.datos.aportes[ID],
  });
  assert.strictEqual(r, 'lista');
  const guardado = bucket.guardados[`aportes/ana/${ID}/descarga.pdf`];
  assert.strictEqual(guardado.opciones.contentType, 'application/pdf');
  assert.match(guardado.opciones.metadata.contentDisposition, /attachment/);
  assert.strictEqual(db.datos.aportes[ID].descargaLista, true);
});

test('si falla, lo anota y no reintenta en bucle', async () => {
  const db = firestoreFalso({
    aportes: { [ID]: { estado: 'aprobada', tipo: 'pdf', docenteUid: 'ana' } },
    aportes_privado: { [ID]: { rutas: [`aportes/ana/${ID}/documento`] } },
  });
  const r = await prepararDescarga({
    db, bucket: bucketFalso({}), aporteId: ID, antes: { estado: 'pendiente' }, despues: db.datos.aportes[ID],
  });
  assert.strictEqual(r, 'error');
  assert.strictEqual(db.datos.aportes[ID].descargaLista, false);
  assert.match(db.datos.aportes[ID].descargaError, /No existe/);

  // El cambio que hizo la propia función no vuelve a disparar el trabajo.
  const otra = await prepararDescarga({
    db, bucket: bucketFalso({}), aporteId: ID,
    antes: { estado: 'aprobada' }, despues: db.datos.aportes[ID],
  });
  assert.strictEqual(otra, 'sin-cambio');
});

test('los videos y lo no publicado no se tocan', async () => {
  const db = firestoreFalso({});
  const nada = (despues) => prepararDescarga({ db, bucket: bucketFalso({}), aporteId: ID, antes: {}, despues });
  assert.strictEqual(await nada({ estado: 'aprobada', tipo: 'video' }), 'video');
  assert.strictEqual(await nada({ estado: 'pendiente', tipo: 'pdf' }), 'no-publicado');
  assert.strictEqual(await nada({ estado: 'aprobada', tipo: 'pdf', descargaLista: true }), 'ya-lista');
});
