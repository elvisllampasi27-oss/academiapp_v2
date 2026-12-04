'use strict';

/**
 * Pasa el código del proyecto de Firebase viejo al nuevo, en un solo paso.
 *
 * Se corre DESPUÉS de `flutterfire configure --project=<ID-NUEVO>`, que ya
 * regeneró lib/firebase_options.dart y android/app/google-services.json:
 *
 *   node tool/cambiar_proyecto.js <ID-NUEVO>
 *
 * Hace esto:
 * - cambia el ID viejo por el nuevo en los enlaces, scripts y documentos;
 * - pone el ID y los appId nuevos en la sección «flutter» de firebase.json
 *   (sin tocar el resto: reglas, hosting, funciones, emuladores);
 * - crea .firebaserc con el proyecto nuevo por defecto y el viejo como
 *   «curso» (`firebase use curso` vuelve a él).
 *
 * No despliega nada ni toca claves. Se puede correr dos veces sin daño.
 */
const fs = require('node:fs');
const path = require('node:path');

const ID_VIEJO = 'academiapp-v2-7b9ce';

/** Archivos donde el ID aparece en enlaces o textos (no se regeneran). */
const ARCHIVOS = [
  'lib/core/enlaces.dart',
  'lib/admin/importar/importar_json.dart',
  'lib/admin/examenes/editor_pregunta.dart',
  'tool/cargar_examenes.js',
  'tool/seed_academico_v2.js',
  'docs/BLAZE.md',
  'docs/ARQUITECTURA.md',
  'docs/PUBLICAR_ANDROID.md',
];

/** Reglas de Firebase para el ID: 6 a 30 caracteres, minúsculas y guiones. */
function validarId(id) {
  return typeof id === 'string' && /^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(id);
}

function reemplazarId(texto, viejo, nuevo) {
  return texto.split(viejo).join(nuevo);
}

/** Saca el projectId y los appId de web y Android de firebase_options.dart. */
function leerOpciones(dart) {
  const bloque = (nombre) => {
    const inicio = dart.indexOf(`static const FirebaseOptions ${nombre} =`);
    if (inicio < 0) return null;
    const fin = dart.indexOf(');', inicio);
    return dart.slice(inicio, fin);
  };
  const campo = (texto, clave) => {
    const m = texto && texto.match(new RegExp(`${clave}: '([^']+)'`));
    return m ? m[1] : null;
  };
  const web = bloque('web');
  const android = bloque('android');
  return {
    projectId: campo(android, 'projectId') ?? campo(web, 'projectId'),
    web: campo(web, 'appId'),
    android: campo(android, 'appId'),
  };
}

/** firebase.json con la sección «flutter» apuntando al proyecto nuevo. */
function actualizarFirebaseJson(config, id, appIds) {
  const copia = JSON.parse(JSON.stringify(config));
  const plataformas = copia.flutter?.platforms;
  if (!plataformas) return copia;
  const android = plataformas.android?.default;
  if (android) {
    android.projectId = id;
    if (appIds.android) android.appId = appIds.android;
  }
  for (const salida of Object.values(plataformas.dart ?? {})) {
    salida.projectId = id;
    salida.configurations ??= {};
    if (appIds.android) salida.configurations.android = appIds.android;
    if (appIds.web) salida.configurations.web = appIds.web;
  }
  return copia;
}

function main(argv, raiz = path.join(__dirname, '..')) {
  const id = argv[0];
  if (!validarId(id)) {
    throw new Error(`Falta el ID nuevo o no es válido: «${id ?? ''}».\n` +
      'Uso: node tool/cambiar_proyecto.js <ID-NUEVO>');
  }
  if (id === ID_VIEJO) throw new Error('Ese es el ID viejo.');

  const leer = (rel) => fs.readFileSync(path.join(raiz, rel), 'utf8');
  const escribir = (rel, texto) =>
    fs.writeFileSync(path.join(raiz, rel), texto);

  const opciones = leerOpciones(leer('lib/firebase_options.dart'));
  if (opciones.projectId !== id) {
    throw new Error(
      `lib/firebase_options.dart sigue en «${opciones.projectId}». ` +
      `Primero corre: flutterfire configure --project=${id} ` +
      '--platforms=android,web --android-package-name=pe.sinchi.academia',
    );
  }

  const cambiados = [];
  for (const rel of ARCHIVOS) {
    const antes = leer(rel);
    const despues = reemplazarId(antes, ID_VIEJO, id);
    if (despues !== antes) {
      escribir(rel, despues);
      cambiados.push(rel);
    }
  }

  const config = JSON.parse(leer('firebase.json'));
  escribir(
    'firebase.json',
    JSON.stringify(actualizarFirebaseJson(config, id, opciones), null, 2) +
      '\n',
  );
  cambiados.push('firebase.json');

  const firebaserc = { projects: { default: id, curso: ID_VIEJO } };
  escribir('.firebaserc', JSON.stringify(firebaserc, null, 2) + '\n');
  cambiados.push('.firebaserc');

  return cambiados;
}

if (require.main === module) {
  try {
    const cambiados = main(process.argv.slice(2));
    console.log('Listo. Archivos cambiados:');
    for (const rel of cambiados) console.log(`  ${rel}`);
    console.log('Revisa con: git diff');
  } catch (e) {
    console.error(e.message);
    process.exit(1);
  }
}

module.exports = {
  ID_VIEJO,
  ARCHIVOS,
  validarId,
  reemplazarId,
  leerOpciones,
  actualizarFirebaseJson,
  main,
};
