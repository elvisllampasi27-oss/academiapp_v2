/**
 * El «alumno virtual» de las pruebas de carga (spec 016): a veces entra por
 * la portada, siempre abre la app y consulta su examen semanal. Cada usuario
 * virtual tiene su propia caché de navegador simulada.
 */
import http from 'k6/http';
import { check, fail, group, sleep } from 'k6';
import { Counter, Rate } from 'k6/metrics';

import { antesDePedir, crearCache, despuesDeResponder } from './cache_navegador.js';
import { tablaResumen } from './resumen.js';

export const BASE_URL = __ENV.BASE_URL || 'https://sinchi-165c8.web.app';
export const FUNCIONES_URL =
  __ENV.FUNCIONES_URL || 'https://us-central1-sinchi-165c8.cloudfunctions.net';

// Llave web pública de Firebase (la misma de lib/firebase_options.dart).
const API_KEY = __ENV.FIREBASE_API_KEY || 'AIzaSyAR3taPxIjthQFnWW-1kJzDNNHdtKgMFfU';

/** Parte de las visitas que llega con el celular «vacío» (primera vez). */
const NUEVOS = Number(__ENV.NUEVOS || 0.1);

/** Parte de las visitas que entra por la portada antes de la app. */
const POR_PORTADA = Number(__ENV.POR_PORTADA || 0.3);

const conCuenta = Boolean(__ENV.K6_CORREO && __ENV.K6_CLAVE);

const pedidosEvitados = new Counter('cache_pedidos_evitados');
const respuestas304 = new Rate('cache_respuestas_304');

// Una por usuario virtual: k6 ejecuta este archivo una vez por cada uno.
const cache = crearCache();

/** Umbrales: los de la spec (§4) y los más amplios de estrés y pico (§6). */
export function umbrales(tipo) {
  const estricto = tipo === 'estricto';
  const resultado = {
    http_req_failed: [estricto ? 'rate<0.01' : 'rate<0.05'],
    'http_req_duration{tipo:hosting}': [estricto ? 'p(95)<800' : 'p(95)<1500'],
    checks: [estricto ? 'rate>0.99' : 'rate>0.95'],
  };
  if (conCuenta) {
    resultado['http_req_duration{tipo:funcion}'] = [
      estricto ? 'p(95)<1500' : 'p(95)<3000',
    ];
  }
  return resultado;
}

/** Se ejecuta una sola vez: inicia sesión con la cuenta de prueba. */
export function preparar() {
  if (!conCuenta) {
    console.warn('Sin K6_CORREO y K6_CLAVE: se mide solo Hosting.');
    return { token: null };
  }
  const res = http.post(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${API_KEY}`,
    JSON.stringify({
      email: __ENV.K6_CORREO,
      password: __ENV.K6_CLAVE,
      returnSecureToken: true,
    }),
    {
      headers: { 'Content-Type': 'application/json', Referer: `${BASE_URL}/` },
      responseType: 'text',
      tags: { tipo: 'login' },
    },
  );
  if (res.status !== 200) {
    fail(`No se pudo iniciar sesión con la cuenta de prueba (HTTP ${res.status}).`);
  }
  return { token: res.json('idToken') };
}

/** Pide un archivo como lo haría el navegador (con su caché). */
function archivo(ruta) {
  const url = `${BASE_URL}${ruta}`;
  const antes = antesDePedir(cache, url, Date.now());
  if (antes.accion === 'usar') {
    pedidosEvitados.add(1);
    return;
  }
  const res = http.get(url, {
    headers: antes.headers,
    tags: { tipo: 'hosting', name: ruta },
  });
  check(res, { 'Hosting responde 200 o 304': (r) => r.status === 200 || r.status === 304 });
  if (antes.accion === 'revalidar') respuestas304.add(res.status === 304);
  despuesDeResponder(cache, url, res.status, res.headers, Date.now());
}

/** Lo primero que pide la app al abrir Exámenes (solo lee). */
function estadoExamenSemanal(token) {
  const res = http.post(
    `${FUNCIONES_URL}/estadoExamenSemanal`,
    JSON.stringify({ data: {} }),
    {
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      responseType: 'text',
      tags: { tipo: 'funcion', name: 'estadoExamenSemanal' },
    },
  );
  check(res, {
    'estadoExamenSemanal responde': (r) =>
      r.status === 200 && typeof r.body === 'string' && r.body.includes('"result"'),
  });
}

/** El alumno lee un poco antes del siguiente paso (2 a 4 s). */
function piensa() {
  sleep(2 + Math.random() * 2);
}

/** Una visita completa del alumno virtual. */
export function alumnoAbreSinchi(datos) {
  if (Math.random() < NUEVOS) cache.clear();

  if (Math.random() < POR_PORTADA) {
    group('Portada', () => {
      archivo('/');
      archivo('/estilo/sinchi.css');
      archivo('/img/puma.webp');
    });
    piensa();
  }

  group('App del alumno', () => {
    archivo('/app/');
    archivo('/app/flutter_bootstrap.js');
    archivo('/app/main.dart.js');
  });
  piensa();

  if (datos && datos.token) {
    group('Examen semanal', () => estadoExamenSemanal(datos.token));
    piensa();
  }
}

/** Resumen en pantalla y en archivos (Markdown y JSON) para el informe. */
export function resumir(data, escenario) {
  const carpeta = __ENV.RESULTADOS || 'k6/resultados';
  const fecha = new Date().toISOString().slice(0, 16).replace('T', ' ');
  const tabla = tablaResumen(data, escenario, `${fecha} UTC`);
  return {
    stdout: `\n${tabla}\n`,
    [`${carpeta}/${escenario}.md`]: tabla,
    [`${carpeta}/${escenario}.json`]: JSON.stringify(data, null, 2),
  };
}
