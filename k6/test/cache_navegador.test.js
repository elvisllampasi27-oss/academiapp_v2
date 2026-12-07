import { test } from 'node:test';
import assert from 'node:assert/strict';

import {
  crearCache,
  antesDePedir,
  despuesDeResponder,
  leerCacheControl,
} from '../lib/cache_navegador.js';

const url = 'https://sinchi.pe/app/main.dart.js';
const T0 = 1_000_000;

test('lee Cache-Control: max-age, no-cache y no-store', () => {
  assert.deepEqual(leerCacheControl('public, max-age=604800'), {
    public: true,
    'max-age': 604800,
  });
  assert.deepEqual(leerCacheControl('no-cache'), { 'no-cache': true });
  assert.deepEqual(leerCacheControl(undefined), {});
});

test('la primera vez se pide sin cabeceras', () => {
  const cache = crearCache();
  assert.deepEqual(antesDePedir(cache, url, T0), { accion: 'pedir', headers: {} });
});

test('mientras sigue fresco no se vuelve a pedir', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'Cache-Control': 'max-age=60', Etag: '"a1"' }, T0);
  assert.equal(antesDePedir(cache, url, T0 + 59_000).accion, 'usar');
});

test('vencido: se revalida con su ETag', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'Cache-Control': 'max-age=60', Etag: '"a1"' }, T0);
  assert.deepEqual(antesDePedir(cache, url, T0 + 61_000), {
    accion: 'revalidar',
    headers: { 'If-None-Match': '"a1"' },
  });
});

test('no-cache: se guarda pero siempre se revalida', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'Cache-Control': 'no-cache', Etag: '"b2"' }, T0);
  assert.equal(antesDePedir(cache, url, T0 + 1).accion, 'revalidar');
});

test('sin ETag revalida con Last-Modified', () => {
  const cache = crearCache();
  const fecha = 'Sun, 06 Dec 2026 20:00:00 GMT';
  despuesDeResponder(cache, url, 200, { 'Last-Modified': fecha }, T0);
  assert.deepEqual(antesDePedir(cache, url, T0 + 1).headers, { 'If-Modified-Since': fecha });
});

test('no-store o sin validadores: se vuelve a pedir entero', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'Cache-Control': 'no-store', Etag: '"c3"' }, T0);
  assert.equal(antesDePedir(cache, url, T0 + 1).accion, 'pedir');
  despuesDeResponder(cache, url, 200, {}, T0);
  assert.equal(antesDePedir(cache, url, T0 + 1).accion, 'pedir');
});

test('un 304 renueva la frescura y conserva el ETag', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'Cache-Control': 'max-age=10', Etag: '"d4"' }, T0);
  despuesDeResponder(cache, url, 304, { 'Cache-Control': 'max-age=10' }, T0 + 20_000);
  assert.equal(antesDePedir(cache, url, T0 + 25_000).accion, 'usar');
  assert.deepEqual(antesDePedir(cache, url, T0 + 31_000).headers, { 'If-None-Match': '"d4"' });
});

test('las cabeceras se leen sin importar mayúsculas', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 200, { 'cache-control': 'max-age=60', etag: '"e5"' }, T0);
  assert.equal(antesDePedir(cache, url, T0 + 1).accion, 'usar');
});

test('un error no se guarda', () => {
  const cache = crearCache();
  despuesDeResponder(cache, url, 503, { 'Cache-Control': 'max-age=60', Etag: '"f6"' }, T0);
  assert.equal(antesDePedir(cache, url, T0 + 1).accion, 'pedir');
});
