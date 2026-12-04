'use strict';

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const {
  ID_VIEJO,
  ARCHIVOS,
  validarId,
  leerOpciones,
  actualizarFirebaseJson,
  main,
} = require('../cambiar_proyecto');

const OPCIONES = (id) => `
class DefaultFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'clave-web',
    appId: '1:111:web:aaa',
    projectId: '${id}',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'clave-android',
    appId: '1:111:android:bbb',
    projectId: '${id}',
  );
}
`;

const FIREBASE_JSON = {
  firestore: { rules: 'firestore.rules' },
  flutter: {
    platforms: {
      android: {
        default: { projectId: ID_VIEJO, appId: '1:9:android:x', fileOutput: 'a' },
      },
      dart: {
        'lib/firebase_options.dart': {
          projectId: ID_VIEJO,
          configurations: { android: '1:9:android:x', web: '1:9:web:y' },
        },
      },
    },
  },
};

/** Un repo de juguete con los archivos que toca el script. */
function repoFalso(idEnOpciones) {
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'cambiar-proyecto-'));
  const escribir = (rel, texto) => {
    fs.mkdirSync(path.dirname(path.join(raiz, rel)), { recursive: true });
    fs.writeFileSync(path.join(raiz, rel), texto);
  };
  for (const rel of ARCHIVOS) escribir(rel, `https://${ID_VIEJO}.web.app/x`);
  escribir('lib/firebase_options.dart', OPCIONES(idEnOpciones));
  escribir('firebase.json', JSON.stringify(FIREBASE_JSON, null, 2));
  return raiz;
}

test('valida el ID nuevo', () => {
  assert.strictEqual(validarId('sinchi-academia'), true);
  assert.strictEqual(validarId('Sinchi'), false);
  assert.strictEqual(validarId('abc'), false);
  assert.strictEqual(validarId('termina-'), false);
  assert.strictEqual(validarId(undefined), false);
});

test('lee el proyecto y los appId de firebase_options.dart', () => {
  assert.deepStrictEqual(leerOpciones(OPCIONES('sinchi-academia')), {
    projectId: 'sinchi-academia',
    web: '1:111:web:aaa',
    android: '1:111:android:bbb',
  });
});

test('firebase.json: cambia solo la sección flutter', () => {
  const nuevo = actualizarFirebaseJson(FIREBASE_JSON, 'sinchi-academia', {
    web: '1:111:web:aaa',
    android: '1:111:android:bbb',
  });
  assert.deepStrictEqual(nuevo.firestore, FIREBASE_JSON.firestore);
  const android = nuevo.flutter.platforms.android.default;
  assert.strictEqual(android.projectId, 'sinchi-academia');
  assert.strictEqual(android.appId, '1:111:android:bbb');
  assert.strictEqual(android.fileOutput, 'a');
  const dart = nuevo.flutter.platforms.dart['lib/firebase_options.dart'];
  assert.deepStrictEqual(dart.configurations, {
    android: '1:111:android:bbb',
    web: '1:111:web:aaa',
  });
  // El original no se toca.
  assert.strictEqual(FIREBASE_JSON.flutter.platforms.android.default.projectId, ID_VIEJO);
});

test('de punta a punta: cambia los archivos y crea .firebaserc', () => {
  const raiz = repoFalso('sinchi-academia');
  const cambiados = main(['sinchi-academia'], raiz);

  for (const rel of ARCHIVOS) {
    const texto = fs.readFileSync(path.join(raiz, rel), 'utf8');
    assert.strictEqual(texto, 'https://sinchi-academia.web.app/x', rel);
  }
  const rc = JSON.parse(fs.readFileSync(path.join(raiz, '.firebaserc'), 'utf8'));
  assert.deepStrictEqual(rc.projects, {
    default: 'sinchi-academia',
    curso: ID_VIEJO,
  });
  assert.ok(cambiados.includes('firebase.json'));

  // Correrlo otra vez no rompe nada.
  main(['sinchi-academia'], raiz);
});

test('se niega si flutterfire todavía no corrió', () => {
  const raiz = repoFalso(ID_VIEJO);
  assert.throws(() => main(['sinchi-academia'], raiz), /flutterfire configure/);
  const texto = fs.readFileSync(path.join(raiz, ARCHIVOS[0]), 'utf8');
  assert.ok(texto.includes(ID_VIEJO), 'no debe tocar nada');
});

test('se niega sin ID o con uno inválido', () => {
  assert.throws(() => main([], repoFalso('x')), /Uso:/);
  assert.throws(() => main(['Mal_ID'], repoFalso('x')), /no es válido/);
});
