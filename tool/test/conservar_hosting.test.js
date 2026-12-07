'use strict';

const test = require('node:test');
const assert = require('node:assert');

const {
  PREFIJOS,
  rutasAConservar,
  urlPublica,
  versionPublicada,
  listarRutas,
  conservar,
} = require('../conservar_hosting');

/** fetch falso: responde según la URL; guarda las URLs pedidas. */
function fetchFalso(respuestas) {
  const pedidas = [];
  const fn = async (url, opciones = {}) => {
    pedidas.push({ url, opciones });
    const r = respuestas[url];
    if (r === undefined) return { ok: false, status: 404, json: async () => ({}), arrayBuffer: async () => new ArrayBuffer(0) };
    if (r instanceof Uint8Array) {
      return { ok: true, status: 200, arrayBuffer: async () => r.buffer.slice(r.byteOffset, r.byteOffset + r.byteLength) };
    }
    return { ok: true, status: 200, json: async () => r };
  };
  fn.pedidas = pedidas;
  return fn;
}

const API = 'https://firebasehosting.googleapis.com/v1beta1';

test('conserva por defecto las figuras de exámenes, temas y el video', () => {
  assert.deepStrictEqual(PREFIJOS, ['/examenes/', '/temas/', '/video/']);
});

test('rutas a conservar: solo bajo los prefijos y que no estén ya compiladas', () => {
  const vivas = [
    '/index.html',
    '/app/main.dart.js',
    '/temas/v1/t1/fig 1.png',
    '/temas/v1/t1/fig2.png',
    '/examenes/admision/01-03-2025/a.webp',
    '/temario/no-es-de-temas.png',
  ];
  const existe = (ruta) => ruta === '/temas/v1/t1/fig2.png';
  assert.deepStrictEqual(rutasAConservar(vivas, PREFIJOS, existe), [
    '/temas/v1/t1/fig 1.png',
    '/examenes/admision/01-03-2025/a.webp',
  ]);
});

test('URL pública: codifica cada parte (espacios y tildes) sin tocar las barras', () => {
  assert.strictEqual(
    urlPublica('sinchi-165c8', '/temas/v1/Álgebra 1/fig 1.png'),
    'https://sinchi-165c8.web.app/temas/v1/%C3%81lgebra%201/fig%201.png',
  );
});

test('versión publicada: desde el canal live', async () => {
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: { release: { version: { name: 'sites/s1/versions/abc' } } },
  });
  assert.strictEqual(await versionPublicada({ sitio: 's1', token: 't', fetch: f }), 'sites/s1/versions/abc');
  assert.strictEqual(f.pedidas[0].opciones.headers.Authorization, 'Bearer t');
});

test('versión publicada: si el canal no la trae, la toma de la última release', async () => {
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: { name: 'sites/s1/channels/live' },
    [`${API}/sites/s1/channels/live/releases?pageSize=1`]: {
      releases: [{ version: { name: 'sites/s1/versions/xyz' } }],
    },
  });
  assert.strictEqual(await versionPublicada({ sitio: 's1', token: 't', fetch: f }), 'sites/s1/versions/xyz');
});

test('versión publicada: un sitio sin publicar no tiene versión', async () => {
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: {},
    [`${API}/sites/s1/channels/live/releases?pageSize=1`]: { releases: [] },
  });
  assert.strictEqual(await versionPublicada({ sitio: 's1', token: 't', fetch: f }), null);
});

test('versión publicada: si la API falla, se detiene (fallar cerrado)', async () => {
  const f = fetchFalso({});
  await assert.rejects(versionPublicada({ sitio: 's1', token: 't', fetch: f }), /404/);
});

test('listar rutas: sigue las páginas hasta el final', async () => {
  const base = `${API}/sites/s1/versions/v/files?pageSize=1000`;
  const f = fetchFalso({
    [base]: { files: [{ path: '/a' }, { path: '/b' }], nextPageToken: 'p2' },
    [`${base}&pageToken=p2`]: { files: [{ path: '/c' }] },
  });
  assert.deepStrictEqual(await listarRutas({ version: 'sites/s1/versions/v', token: 't', fetch: f }), ['/a', '/b', '/c']);
});

test('conservar: baja solo lo que falta y lo escribe en su lugar', async () => {
  const contenido = new Uint8Array([1, 2, 3]);
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: { release: { version: { name: 'sites/s1/versions/v' } } },
    [`${API}/sites/s1/versions/v/files?pageSize=1000`]: {
      files: [{ path: '/index.html' }, { path: '/temas/x.png' }, { path: '/examenes/y.png' }],
    },
    'https://s1.web.app/temas/x.png': contenido,
  });
  const escritos = {};
  const resultado = await conservar({
    sitio: 's1',
    token: 't',
    fetch: f,
    existe: (ruta) => ruta === '/examenes/y.png',
    escribir: (ruta, datos) => {
      escritos[ruta] = Array.from(datos);
    },
  });
  assert.deepStrictEqual(resultado, { version: 'sites/s1/versions/v', conservadas: ['/temas/x.png'] });
  assert.deepStrictEqual(escritos, { '/temas/x.png': [1, 2, 3] });
});

test('conservar: si una descarga falla, se detiene', async () => {
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: { release: { version: { name: 'sites/s1/versions/v' } } },
    [`${API}/sites/s1/versions/v/files?pageSize=1000`]: { files: [{ path: '/temas/x.png' }] },
  });
  await assert.rejects(
    conservar({ sitio: 's1', token: 't', fetch: f, existe: () => false, escribir: () => {} }),
    /temas\/x\.png/,
  );
});

test('conservar: un sitio nunca publicado no baja nada', async () => {
  const f = fetchFalso({
    [`${API}/sites/s1/channels/live`]: {},
    [`${API}/sites/s1/channels/live/releases?pageSize=1`]: {},
  });
  const r = await conservar({ sitio: 's1', token: 't', fetch: f, existe: () => false, escribir: () => {} });
  assert.deepStrictEqual(r, { version: null, conservadas: [] });
});
