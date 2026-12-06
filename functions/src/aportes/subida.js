'use strict';

/**
 * Subida de aportes (parte 3). Dos pasos, como un mozo que toma el pedido
 * y después confirma que el plato llegó:
 *
 * 1. pedirSubidaAporte: revisa quién es, los interruptores, los datos y
 *    las cuotas; crea aportes/{id} en «subiendo» y devuelve las rutas de
 *    Storage donde la app sube los archivos (las reglas de Storage solo
 *    dejan subir ahí mientras el aporte esté en «subiendo»).
 * 2. confirmarSubidaAporte: mira en Storage que los archivos estén y
 *    cumplan los límites, y pasa el aporte a «pendiente» (lo revisa el
 *    admin en el panel).
 *
 * Idempotente: la app genera el aporteId y lo repite en los reintentos;
 * un reintento devuelve las mismas rutas sin gastar otra cuota.
 * Todo lo que llega de la app se trata como dato no confiable.
 */
const { HttpsError } = require('firebase-functions/v2/https');

const TIPOS = ['video', 'pdf', 'fotos'];

/** Tipos de archivo aceptados (además, las reglas de Storage los filtran). */
const CONTENIDO = {
  video: /^video\/(mp4|quicktime|webm|3gpp)$/,
  pdf: /^application\/pdf$/,
  fotos: /^image\/(jpeg|png|webp)$/,
};

/** Cuánto vale el ticket de subida. */
const VIGENCIA_SUBIDA_MS = 60 * 60 * 1000;

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
const HASH = /^[a-f0-9]{64}$/;

/** Día de Lima (UTC-5, sin horario de verano): '2026-12-03'. */
function diaLima(ms) {
  return new Date(ms - 5 * 60 * 60 * 1000).toISOString().slice(0, 10);
}

const malo = (mensaje) => new HttpsError('invalid-argument', mensaje);

function texto(valor, min, max, nombre) {
  const t = typeof valor === 'string' ? valor.trim() : '';
  if (t.length < min || t.length > max) {
    throw malo(`${nombre}: de ${min} a ${max} caracteres.`);
  }
  return t;
}

function entero(valor, min, max, nombre) {
  if (!Number.isInteger(valor) || valor < min || valor > max) {
    throw malo(`${nombre} fuera de rango.`);
  }
  return valor;
}

/** Revisa y limpia lo que manda la app. Lanza invalid-argument si falla. */
function validarPedido(datos, config) {
  const d = datos && typeof datos === 'object' ? datos : {};
  const aporteId = String(d.aporteId || '');
  if (!UUID.test(aporteId)) throw malo('aporteId inválido.');
  const tipo = d.tipo;
  if (!TIPOS.includes(tipo)) throw malo('Tipo de aporte inválido.');
  if (!HASH.test(String(d.hash || ''))) throw malo('Huella inválida.');

  const limpio = {
    aporteId,
    tipo,
    titulo: texto(d.titulo, 3, 80, 'Título'),
    descripcion: d.descripcion == null ? '' : texto(d.descripcion, 0, 280, 'Descripción'),
    curso: texto(d.curso, 2, 60, 'Curso'),
    tema: texto(d.tema, 2, 80, 'Tema'),
    hash: d.hash,
    fotos: 0,
    duracionSeg: 0,
  };

  if (tipo === 'video') {
    limpio.duracionSeg = entero(d.duracionSeg, 1, config.maxSegVideo, 'Duración');
    limpio.bytes = entero(d.bytes, 1, config.maxBytesVideo, 'Peso del video');
  } else if (tipo === 'pdf') {
    limpio.bytes = entero(d.bytes, 1, config.maxBytesPdf, 'Peso del PDF');
  } else {
    limpio.fotos = entero(d.fotos, 1, config.maxFotos, 'Cantidad de fotos');
    limpio.bytes = entero(d.bytes, 1, config.maxBytesFoto * limpio.fotos, 'Peso de las fotos');
  }

  if (d.terminosVersion !== config.terminosVersion) {
    throw new HttpsError('failed-precondition', 'Acepta los términos de Aportes vigentes.');
  }
  return limpio;
}

/** Dónde sube la app cada archivo del aporte. */
function rutasDe(uid, aporteId, tipo, fotos) {
  const base = `aportes/${uid}/${aporteId}`;
  if (tipo === 'video') return [`${base}/video`];
  if (tipo === 'pdf') return [`${base}/documento`];
  return Array.from({ length: fotos }, (_, i) => `${base}/foto-${i + 1}`);
}

/**
 * Cuotas del docente y tope global. Devuelve null si puede subir, o el
 * motivo. El admin no tiene cuotas propias.
 */
function revisarCuotas({ docente, global, ahoraMs, dia, config, esAdmin }) {
  const d = docente && docente.dia === dia ? docente : { ...docente, subidasHoy: 0 };
  if ((global?.subidas || 0) >= config.topeGlobalSubidasDia) {
    return 'Por hoy ya se llenó el cupo de subidas. Prueba mañana.';
  }
  if (esAdmin) return null;
  const maximo = d?.bandera ? 1 : config.maxSubidasDia;
  if ((d?.subidasHoy || 0) >= maximo) {
    return `Por hoy ya subiste ${maximo}. Vuelve mañana.`;
  }
  if ((d?.pendientes || 0) >= config.maxPendientes) {
    return 'Tienes muchos aportes en revisión. Espera a que se revisen.';
  }
  const ultima = d?.ultimaSubidaMs || 0;
  if (ahoraMs - ultima < config.esperaSegundos * 1000) {
    return 'Espera un minuto antes de subir otro.';
  }
  return null;
}

/**
 * Paso 1. `marca(ms)` convierte a Timestamp (en las pruebas, un número).
 * Devuelve { aporteId, rutas, venceMs, reintento }.
 */
async function pedirSubida({ db, uid, esAdmin, datos, config, ahoraMs, marca }) {
  if (!config.activo) throw new HttpsError('unavailable', 'Aportes está apagado.');
  // «Solo administradores» decide quién VE el scroll; los docentes aprobados
  // suben igual, para que haya contenido antes de abrirlo a los alumnos.
  const docenteSnap = await db.collection('docentes').doc(uid).get();
  if (!esAdmin && !docenteSnap.exists) {
    throw new HttpsError('permission-denied', 'Solo los docentes aprobados suben aportes.');
  }
  const p = validarPedido(datos, config);
  const dia = diaLima(ahoraMs);
  const rutas = rutasDe(uid, p.aporteId, p.tipo, p.fotos);

  const refAporte = db.collection('aportes').doc(p.aporteId);
  const refPrivado = db.collection('aportes_privado').doc(p.aporteId);
  const refDocente = db.collection('aportes_docente').doc(uid);
  const refGlobal = db.collection('aportes_global').doc(dia);
  const refHash = db.collection('aportes_hash').doc(p.hash);

  return db.runTransaction(async (tx) => {
    const [aporte, docente, global, huella] = await Promise.all([
      tx.get(refAporte),
      tx.get(refDocente),
      tx.get(refGlobal),
      tx.get(refHash),
    ]);

    if (aporte.exists) {
      const a = aporte.data();
      if (a.docenteUid === uid && a.estado === 'subiendo' && a.subidaVenceMs > ahoraMs) {
        return { aporteId: p.aporteId, rutas, venceMs: a.subidaVenceMs, reintento: true };
      }
      throw new HttpsError('already-exists', 'Ese aporte ya existe.');
    }
    if (huella.exists) {
      throw new HttpsError('already-exists', 'Ese archivo ya se subió antes.');
    }
    const motivo = revisarCuotas({
      docente: docente.exists ? docente.data() : null,
      global: global.exists ? global.data() : null,
      ahoraMs,
      dia,
      config,
      esAdmin,
    });
    if (motivo) throw new HttpsError('resource-exhausted', motivo);

    const previo = docente.exists ? docente.data() : {};
    const mismoDia = previo.dia === dia;
    const venceMs = ahoraMs + VIGENCIA_SUBIDA_MS;
    const nombre = docenteSnap.exists ? docenteSnap.data().nombre : null;

    tx.set(refAporte, {
      docenteUid: uid,
      docenteNombre: typeof nombre === 'string' ? nombre : 'Sinchi',
      tipo: p.tipo,
      titulo: p.titulo,
      descripcion: p.descripcion,
      curso: p.curso,
      tema: p.tema,
      estado: 'subiendo',
      bytes: p.bytes,
      duracionSeg: p.duracionSeg,
      fotos: p.fotos,
      creadoEn: marca(ahoraMs),
      actualizadoEn: marca(ahoraMs),
      subidaVenceMs: venceMs,
    });
    tx.set(refPrivado, {
      hash: p.hash,
      rutas,
      historial: [{ a: 'subiendo', ms: ahoraMs }],
    });
    tx.set(refHash, { aporteId: p.aporteId });
    tx.set(refDocente, {
      dia,
      subidasHoy: (mismoDia ? previo.subidasHoy || 0 : 0) + 1,
      pendientes: (previo.pendientes || 0) + 1,
      ultimaSubidaMs: ahoraMs,
      bandera: previo.bandera === true,
    }, { merge: true });
    tx.set(refGlobal, { subidas: ((global.exists && global.data().subidas) || 0) + 1 });

    return { aporteId: p.aporteId, rutas, venceMs, reintento: false };
  });
}

/** Límite de peso de un archivo según el tipo del aporte. */
function pesoMaximo(tipo, config) {
  if (tipo === 'video') return config.maxBytesVideo;
  if (tipo === 'pdf') return config.maxBytesPdf;
  return config.maxBytesFoto;
}

/**
 * Paso 2. `bucket` es el de Storage (en las pruebas, uno falso con
 * file(ruta).getMetadata()). Devuelve { estado }.
 */
async function confirmarSubida({ db, bucket, uid, aporteId, config, ahoraMs, marca }) {
  if (!UUID.test(String(aporteId || ''))) throw malo('aporteId inválido.');
  const refAporte = db.collection('aportes').doc(aporteId);
  const refPrivado = db.collection('aportes_privado').doc(aporteId);
  const [aporteSnap, privadoSnap] = await Promise.all([refAporte.get(), refPrivado.get()]);
  if (!aporteSnap.exists || aporteSnap.data().docenteUid !== uid) {
    throw new HttpsError('not-found', 'No encontramos ese aporte.');
  }
  const aporte = aporteSnap.data();
  if (aporte.estado !== 'subiendo') return { estado: aporte.estado };
  const privado = privadoSnap.data() || {};

  // Lo que hay de verdad en Storage (no lo que dijo la app).
  const problemas = [];
  let total = 0;
  for (const ruta of privado.rutas || []) {
    let meta;
    try {
      [meta] = await bucket.file(ruta).getMetadata();
    } catch (e) {
      throw new HttpsError('failed-precondition', 'Todavía falta subir un archivo.');
    }
    const peso = Number(meta.size) || 0;
    total += peso;
    if (peso > pesoMaximo(aporte.tipo, config)) problemas.push('peso');
    if (!CONTENIDO[aporte.tipo].test(String(meta.contentType || ''))) problemas.push('tipo');
  }

  if (problemas.length > 0) {
    await descartar({ db, aporteId, uid, privado, motivo: problemas[0], ahoraMs, marca });
    throw malo(problemas[0] === 'peso'
      ? 'El archivo pesa más de lo permitido.'
      : 'Ese tipo de archivo no se acepta.');
  }

  await refAporte.set({
    estado: 'pendiente',
    bytes: total,
    actualizadoEn: marca(ahoraMs),
  }, { merge: true });
  await refPrivado.set({
    historial: [...(privado.historial || []), { a: 'pendiente', ms: ahoraMs }],
  }, { merge: true });
  return { estado: 'pendiente' };
}

/**
 * Un aporte que no llegó bien: queda «descartada», libera la huella y la
 * cuota de pendientes. No cuenta contra la reputación del docente.
 */
async function descartar({ db, aporteId, uid, privado, motivo, ahoraMs, marca }) {
  await db.collection('aportes').doc(aporteId).set({
    estado: 'descartada',
    motivoCodigo: motivo,
    actualizadoEn: marca(ahoraMs),
  }, { merge: true });
  await db.collection('aportes_privado').doc(aporteId).set({
    historial: [...(privado.historial || []), { a: 'descartada', ms: ahoraMs, motivo }],
  }, { merge: true });
  if (privado.hash) await db.collection('aportes_hash').doc(privado.hash).delete();
  const refDocente = db.collection('aportes_docente').doc(uid);
  const docente = (await refDocente.get()).data() || {};
  await refDocente.set({ pendientes: Math.max(0, (docente.pendientes || 0) - 1) }, { merge: true });
}

module.exports = {
  TIPOS,
  VIGENCIA_SUBIDA_MS,
  diaLima,
  validarPedido,
  rutasDe,
  revisarCuotas,
  pedirSubida,
  confirmarSubida,
  descartar,
};
