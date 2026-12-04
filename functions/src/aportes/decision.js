'use strict';

/**
 * Lo que decide el administrador en el tablero del panel (parte 4). Solo
 * el servidor cambia el estado de un aporte: aquí se valida que el paso
 * exista, se anota en registro_admin y se actualizan las cuotas y la
 * reputación del docente, todo en una sola transacción.
 */
const { HttpsError } = require('firebase-functions/v2/https');

/** Qué acción lleva de qué estados a cuál. Lo que no está, se rechaza. */
const ACCIONES = {
  aprobar: { desde: ['pendiente', 'oculta'], a: 'aprobada', verbo: 'Publicó' },
  rechazar: { desde: ['pendiente'], a: 'rechazada', verbo: 'No publicó' },
  ocultar: { desde: ['aprobada'], a: 'oculta', verbo: 'Ocultó' },
  reabrir: { desde: ['rechazada'], a: 'pendiente', verbo: 'Reabrió' },
};

/** Rechazar u ocultar necesita un motivo: lo ve el docente. */
const PIDEN_MOTIVO = ['rechazar', 'ocultar'];

/**
 * Últimos resultados del docente (hasta [ventana]) y si queda con bandera:
 * [umbral] o más rechazos en esa ventana. La bandera solo la quita el
 * administrador (aquí nunca se apaga sola).
 */
function reputacion(previos, resultado, { reputacionVentana, reputacionUmbral }) {
  const lista = [...(Array.isArray(previos) ? previos : []), resultado].slice(-reputacionVentana);
  const rechazos = lista.filter((r) => r === 'rechazada').length;
  return { ultimosResultados: lista, conBandera: rechazos >= reputacionUmbral };
}

async function decidir({ db, admin, aporteId, accion, motivo, config, ahoraMs, marca }) {
  const regla = ACCIONES[accion];
  if (!regla) throw new HttpsError('invalid-argument', 'Acción desconocida.');
  if (typeof aporteId !== 'string' || !/^[0-9a-f-]{36}$/.test(aporteId)) {
    throw new HttpsError('invalid-argument', 'aporteId inválido.');
  }
  const texto = typeof motivo === 'string' ? motivo.trim() : '';
  if (PIDEN_MOTIVO.includes(accion) && (texto.length < 5 || texto.length > 300)) {
    throw new HttpsError('invalid-argument', 'Escribe un motivo (de 5 a 300 caracteres).');
  }

  const refAporte = db.collection('aportes').doc(aporteId);
  const refPrivado = db.collection('aportes_privado').doc(aporteId);

  return db.runTransaction(async (tx) => {
    const aporteSnap = await tx.get(refAporte);
    if (!aporteSnap.exists) throw new HttpsError('not-found', 'Ese aporte no existe.');
    const aporte = aporteSnap.data();
    if (!regla.desde.includes(aporte.estado)) {
      throw new HttpsError('failed-precondition', `No se puede ${accion} un aporte «${aporte.estado}».`);
    }
    const refDocente = db.collection('aportes_docente').doc(aporte.docenteUid);
    const [privadoSnap, docenteSnap] = await Promise.all([tx.get(refPrivado), tx.get(refDocente)]);
    const privado = privadoSnap.exists ? privadoSnap.data() : {};
    const docente = docenteSnap.exists ? docenteSnap.data() : {};

    const cambios = {
      estado: regla.a,
      actualizadoEn: marca(ahoraMs),
      motivoTexto: PIDEN_MOTIVO.includes(accion) ? texto : null,
    };
    if (accion === 'aprobar') cambios.aprobadoEn = marca(ahoraMs);
    tx.set(refAporte, cambios, { merge: true });

    tx.set(refPrivado, {
      historial: [
        ...(privado.historial || []),
        { a: regla.a, ms: ahoraMs, adminUid: admin.uid, ...(texto ? { motivo: texto } : {}) },
      ],
    }, { merge: true });

    // Cuotas y reputación: salir de «pendiente» libera un lugar; volver a
    // «pendiente» lo ocupa. Solo la primera decisión cuenta para la
    // reputación.
    const sale = aporte.estado === 'pendiente';
    const entra = regla.a === 'pendiente';
    const cuotas = {
      pendientes: Math.max(0, (docente.pendientes || 0) + (entra ? 1 : 0) - (sale ? 1 : 0)),
    };
    if (sale && (regla.a === 'aprobada' || regla.a === 'rechazada')) {
      const r = reputacion(docente.ultimosResultados, regla.a, config);
      cuotas.ultimosResultados = r.ultimosResultados;
      if (r.conBandera) cuotas.bandera = true;
    }
    tx.set(refDocente, cuotas, { merge: true });

    tx.set(db.collection('registro_admin').doc(), {
      tipo: 'aporte',
      descripcion: `${regla.verbo} el aporte "${aporte.titulo}" de ${aporte.docenteNombre}`,
      usuarioId: aporte.docenteUid,
      adminUid: admin.uid,
      adminCorreo: admin.correo || 'admin',
      fecha: marca(ahoraMs),
    });

    return { estado: regla.a };
  });
}

module.exports = { ACCIONES, reputacion, decidir };
