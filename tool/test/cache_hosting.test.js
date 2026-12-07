'use strict';

/**
 * Caché de Firebase Hosting (specs/014-cache-hosting).
 * Revisa las cabeceras de firebase.json: lo que cambia con cada versión se
 * revalida siempre (no-cache) y lo pesado que casi no cambia dura 7 días.
 * Las reglas no se pisan: cada ruta recibe un solo Cache-Control.
 */

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const firebase = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', 'firebase.json'), 'utf8'));
const reglas = firebase.hosting.headers;

/** Glob de Hosting a expresión regular (lo que usa este proyecto: **, *, @(a|b)). */
function globARegex(glob) {
  let g = glob.replace(/^\//, '');
  let re = '';
  for (let i = 0; i < g.length; i++) {
    const c = g[i];
    if (g.startsWith('**/', i)) {
      re += '(?:.*/)?';
      i += 2;
    } else if (g.startsWith('**', i)) {
      re += '.*';
      i += 1;
    } else if (c === '*') {
      re += '[^/]*';
    } else if (g.startsWith('@(', i)) {
      const fin = g.indexOf(')', i);
      re += `(?:${g.slice(i + 2, fin)})`;
      i = fin;
    } else {
      re += c.replace(/[.+?^${}()|[\]\\]/g, '\\$&');
    }
  }
  return new RegExp(`^${re}$`);
}

/** Valores de Cache-Control de todas las reglas que tocan [ruta]. */
function cacheDe(ruta) {
  const r = ruta.replace(/^\//, '');
  const valores = new Set();
  for (const regla of reglas) {
    if (!globARegex(regla.source).test(r)) continue;
    for (const h of regla.headers) if (h.key === 'Cache-Control') valores.add(h.value);
  }
  return [...valores];
}

const SIETE_DIAS = 'public, max-age=604800';
const REVALIDAR = 'no-cache';

test('el traductor de globs entiende los patrones del proyecto', () => {
  assert.ok(globARegex('**/*.@(png|webp)').test('img/puma.webp'));
  assert.ok(globARegex('**/*.@(png|webp)').test('logo.png'));
  assert.ok(!globARegex('**/*.@(png|webp)').test('img/puma.webpx'));
  assert.ok(globARegex('/temas/**').test('temas/v1/t/a.png'));
  assert.ok(globARegex('/app/').test('app/'));
  assert.ok(!globARegex('/app/').test('app/main.dart.js'));
});

test('imágenes, fuentes, audio y video: 7 días', () => {
  for (const ruta of [
    '/img/puma.webp',
    '/favicon.png',
    '/app/assets/assets/puma/rostro.webp',
    '/app/assets/assets/fonts/ComicNeue-Bold.ttf',
    '/app/assets/fonts/MaterialIcons-Regular.otf',
    '/app/icons/Icon-192.png',
    '/video/matricula.mp4',
  ]) {
    assert.deepStrictEqual(cacheDe(ruta), [SIETE_DIAS], ruta);
  }
});

test('código y puntos de entrada: se revalidan siempre (no quedan viejos)', () => {
  for (const ruta of [
    '/index.html',
    '/premium/index.html',
    '/app/index.html',
    '/app/main.dart.js',
    '/app/flutter_bootstrap.js',
    '/app/flutter_service_worker.js',
    '/app/version.json',
    '/app/manifest.json',
    '/app/assets/AssetManifest.bin',
    '/app/assets/AssetManifest.bin.json',
    '/app/assets/FontManifest.json',
    '/admin/main.dart.js',
    '/app/canvaskit/canvaskit.wasm',
    '/estilo/sinchi.css',
  ]) {
    assert.deepStrictEqual(cacheDe(ruta), [REVALIDAR], ruta);
  }
});

test('las páginas sin extensión (/, /app/, /admin/, /premium/…) se revalidan', () => {
  for (const ruta of ['/', '/app/', '/admin/', '/premium/', '/terminos/', '/devoluciones/', '/privacidad/', '/eliminar-cuenta/', '/libro-de-reclamaciones/']) {
    assert.deepStrictEqual(cacheDe(ruta), [REVALIDAR], ruta);
  }
});

test('las figuras de exámenes y temas: CORS abierto y 7 días por ser imágenes', () => {
  for (const carpeta of ['/examenes/**', '/temas/**']) {
    const regla = reglas.find((r) => r.source === carpeta);
    assert.ok(regla, carpeta);
    const h = Object.fromEntries(regla.headers.map((x) => [x.key, x.value]));
    assert.strictEqual(h['Access-Control-Allow-Origin'], '*');
    // El tiempo lo decide el tipo de archivo, para que las reglas no se pisen.
    assert.strictEqual(h['Cache-Control'], undefined);
  }
  assert.deepStrictEqual(cacheDe('/temas/v1/t1/fig.png'), [SIETE_DIAS]);
  assert.deepStrictEqual(cacheDe('/examenes/admision/01-03-2025/a.webp'), [SIETE_DIAS]);
});

test('ninguna ruta recibe dos Cache-Control distintos', () => {
  const muestras = [
    '/temas/v1/t1/datos.json',
    '/examenes/admision/01-03-2025/a.png',
    '/app/assets/NOTICES',
    '/app/',
    '/img/puma-icono.webp',
  ];
  for (const ruta of muestras) assert.ok(cacheDe(ruta).length <= 1, `${ruta}: ${cacheDe(ruta)}`);
});
