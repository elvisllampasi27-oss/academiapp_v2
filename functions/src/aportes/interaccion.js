'use strict';

/**
 * Lo que hace el alumno en el scroll (parte 5): me gusta, guardar y pedir
 * un tema. Va por el servidor para que los contadores del aporte no se
 * puedan inflar desde la app: cada alumno cuenta una vez.
 */
const crypto = require('crypto');
const { HttpsError } = require('firebase-functions/v2/https');
const { puedeVerAportes } = require('./configuracion');

const MARCAS = { meGusta: 'meGusta', guardado: 'guardados' };

function revisarAcceso(config, uid, esAdmin) {
  if (!puedeVerAportes(config, { uid, esAdmin })) {
    throw new HttpsError('failed-precondition', 'Aportes no está disponible.');
  }
}

function idValido(aporteId) {
  if (typeof aporteId !== 'string' || !/^[0-9a-f-]{36}$/.test(aporteId)) {
    throw new HttpsError('invalid-argument', 'aporteId inválido.');
  }
}

/**
 * Pone o quita «me gusta» o «guardado». Repetir lo mismo no cambia nada.
 * Devuelve cómo quedó la marca del alumno y el contador del aporte.
 */
async function marcar({ db, uid, esAdmin, datos, config, ahoraMs, marca }) {
  revisarAcceso(config, uid, esAdmin);
  const { aporteId, cual, valor } = datos || {};
  idValido(aporteId);
  const contador = MARCAS[cual];
  if (!contador || typeof valor !== 'boolean') {
    throw new HttpsError('invalid-argument', 'Marca inválida.');
  }

  const refAporte = db.collection('aportes').doc(aporteId);
  const refMarca = db.collection('aportes_marcas').doc(`${uid}_${aporteId}`);
  return db.runTransaction(async (tx) => {
    const [aporteSnap, marcaSnap] = await Promise.all([tx.get(refAporte), tx.get(refMarca)]);
    if (!aporteSnap.exists || aporteSnap.data().estado !== 'aprobada') {
      throw new HttpsError('not-found', 'Ese aporte ya no está publicado.');
    }
    const aporte = aporteSnap.data();
    const previa = marcaSnap.exists ? marcaSnap.data() : {};
    const antes = previa[cual] === true;
    const cuenta = Math.max(0, (aporte[contador] || 0) + (valor === antes ? 0 : valor ? 1 : -1));

    if (valor !== antes) {
      tx.set(refAporte, { [contador]: cuenta }, { merge: true });
      tx.set(refMarca, {
        uid,
        aporteId,
        [cual]: valor,
        ...(cual === 'guardado' ? { guardadoEn: valor ? marca(ahoraMs) : null } : {}),
        actualizadoEn: marca(ahoraMs),
      }, { merge: true });
    }
    return { [cual]: valor, cuenta };
  });
}

/** Mismo curso y tema → mismo documento (sin barras ni espacios raros). */
function idPedido(curso, tema) {
  return crypto.createHash('sha1').update(`${curso}\n${tema}`).digest('hex');
}

function texto(valor, nombre) {
  const t = typeof valor === 'string' ? valor.trim() : '';
  if (t.length < 1 || t.length > 80) {
    throw new HttpsError('invalid-argument', `${nombre} inválido.`);
  }
  return t;
}

/**
 * «Pedir este tema»: cada alumno cuenta una vez por tema. Los docentes ven
 * los temas más pedidos al subir.
 */
async function pedirTema({ db, uid, esAdmin, datos, config, ahoraMs, marca }) {
  revisarAcceso(config, uid, esAdmin);
  const curso = texto(datos?.curso, 'Curso');
  const tema = texto(datos?.tema, 'Tema');
  const id = idPedido(curso, tema);
  const refPedido = db.collection('aportes_pedidos').doc(id);
  const refAlumno = db.collection('aportes_pedidos_alumnos').doc(`${id}_${uid}`);

  return db.runTransaction(async (tx) => {
    const [pedidoSnap, alumnoSnap] = await Promise.all([tx.get(refPedido), tx.get(refAlumno)]);
    const pedidos = pedidoSnap.exists ? pedidoSnap.data().pedidos || 0 : 0;
    if (alumnoSnap.exists) return { nuevo: false, pedidos };
    tx.set(refAlumno, { uid, pedidoId: id, creadoEn: marca(ahoraMs) });
    tx.set(refPedido, {
      curso,
      tema,
      pedidos: pedidos + 1,
      ultimoEn: marca(ahoraMs),
    }, { merge: true });
    return { nuevo: true, pedidos: pedidos + 1 };
  });
}

module.exports = { marcar, pedirTema, idPedido };
