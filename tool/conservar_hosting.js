'use strict';

/**
 * Baja del sitio publicado las figuras que no están en git, para que un
 * despliegue de Hosting no las borre (specs/013, CA-1.6).
 *
 * `hosting/examenes/` y `hosting/temas/` se generan en la PC del admin con
 * los scripts de tool/ y están en .gitignore. `firebase deploy --only hosting`
 * reemplaza el sitio entero, así que el CD (que compila desde git) las
 * borraría. Este script lista los archivos de la versión publicada (API REST
 * de Firebase Hosting) y descarga a hosting/ los que caen en PREFIJOS y no
 * existen en la compilación.
 *
 * Uso (en el CD, con la credencial de google-github-actions/auth):
 *   node tool/conservar_hosting.js --sitio sinchi-165c8 --dir hosting
 *
 * Falla cerrado: si no puede listar o bajar algo, termina con error y el CD
 * no despliega Hosting.
 */

const fs = require('node:fs');
const path = require('node:path');

const API = 'https://firebasehosting.googleapis.com/v1beta1';
const PREFIJOS = Object.freeze(['/examenes/', '/temas/', '/video/']);
const EN_PARALELO = 8;

/** Rutas publicadas bajo [prefijos] que no están ya en la compilación. */
function rutasAConservar(rutas, prefijos, existe) {
  return rutas.filter((r) => prefijos.some((p) => r.startsWith(p)) && !existe(r));
}

/** URL pública de una ruta del sitio, con cada parte codificada. */
function urlPublica(sitio, ruta) {
  const partes = ruta.split('/').map((p) => encodeURIComponent(p));
  return `https://${sitio}.web.app${partes.join('/')}`;
}

async function pedirJson(fetch, url, token) {
  const r = await fetch(url, { headers: { Authorization: `Bearer ${token}` } });
  if (!r.ok) throw new Error(`Hosting respondió ${r.status} a ${url}`);
  return r.json();
}

/** Nombre de la versión publicada en el canal live, o null si nunca se publicó. */
async function versionPublicada({ sitio, token, fetch }) {
  const canal = await pedirJson(fetch, `${API}/sites/${sitio}/channels/live`, token);
  const desdeCanal = canal && canal.release && canal.release.version && canal.release.version.name;
  if (desdeCanal) return desdeCanal;
  const lista = await pedirJson(fetch, `${API}/sites/${sitio}/channels/live/releases?pageSize=1`, token);
  const ultima = lista && Array.isArray(lista.releases) ? lista.releases[0] : null;
  return (ultima && ultima.version && ultima.version.name) || null;
}

/** Todas las rutas de una versión, siguiendo las páginas. */
async function listarRutas({ version, token, fetch }) {
  const rutas = [];
  let pagina = null;
  do {
    let url = `${API}/${version}/files?pageSize=1000`;
    if (pagina) url += `&pageToken=${encodeURIComponent(pagina)}`;
    const r = await pedirJson(fetch, url, token);
    for (const f of r.files || []) if (f && typeof f.path === 'string') rutas.push(f.path);
    pagina = r.nextPageToken || null;
  } while (pagina);
  return rutas;
}

/** Descarga lo que falta. Devuelve la versión y las rutas conservadas. */
async function conservar({ sitio, token, fetch, existe, escribir, prefijos = PREFIJOS }) {
  const version = await versionPublicada({ sitio, token, fetch });
  if (!version) return { version: null, conservadas: [] };
  const rutas = rutasAConservar(await listarRutas({ version, token, fetch }), prefijos, existe);

  const cola = [...rutas];
  async function trabajador() {
    while (cola.length) {
      const ruta = cola.shift();
      const r = await fetch(urlPublica(sitio, ruta));
      if (!r.ok) throw new Error(`No se pudo bajar ${ruta} (${r.status})`);
      escribir(ruta, new Uint8Array(await r.arrayBuffer()));
    }
  }
  await Promise.all(Array.from({ length: Math.min(EN_PARALELO, cola.length) }, trabajador));
  return { version, conservadas: rutas };
}

function leerArgumentos(argv) {
  const args = { sitio: 'sinchi-165c8', dir: 'hosting' };
  for (let i = 0; i < argv.length; i += 2) {
    const clave = argv[i].replace(/^--/, '');
    if (!['sitio', 'dir'].includes(clave) || argv[i + 1] === undefined) {
      throw new Error(`Argumento no válido: ${argv[i]}. Uso: --sitio <id> --dir <carpeta>`);
    }
    args[clave] = argv[i + 1];
  }
  return args;
}

async function main(argv) {
  const { sitio, dir } = leerArgumentos(argv);
  const { applicationDefault } = require('firebase-admin/app');
  const { access_token: token } = await applicationDefault().getAccessToken();
  const raiz = path.resolve(dir);
  const local = (ruta) => path.join(raiz, ...ruta.split('/'));
  return conservar({
    sitio,
    token,
    fetch: globalThis.fetch,
    existe: (ruta) => fs.existsSync(local(ruta)),
    escribir: (ruta, datos) => {
      fs.mkdirSync(path.dirname(local(ruta)), { recursive: true });
      fs.writeFileSync(local(ruta), datos);
    },
  });
}

if (require.main === module) {
  main(process.argv.slice(2))
    .then(({ version, conservadas }) => {
      console.log(`Versión publicada: ${version || '(ninguna)'}`);
      console.log(`Archivos conservados: ${conservadas.length}`);
      for (const r of conservadas) console.log(`  ${r}`);
    })
    .catch((e) => {
      console.error(e.message);
      process.exit(1);
    });
}

module.exports = {
  PREFIJOS,
  rutasAConservar,
  urlPublica,
  versionPublicada,
  listarRutas,
  conservar,
  leerArgumentos,
};
