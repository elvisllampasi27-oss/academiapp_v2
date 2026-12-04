'use strict';

/**
 * Subidas que quedaron a medias (el docente cerró la app o se fue la
 * señal): pasada la hora de vigencia, el aporte queda «descartada», se
 * libera su lugar en la cola del docente y se borra lo que alcanzó a subir.
 * Corre cada hora (funciones.js).
 */
const { descartar } = require('./subida');

async function limpiarVencidas({ db, bucket, ahoraMs, marca, lote = 200 }) {
  const q = await db.collection('aportes').where('estado', '==', 'subiendo').limit(lote).get();
  let descartados = 0;
  for (const d of q.docs) {
    const a = d.data();
    if (!(a.subidaVenceMs < ahoraMs)) continue;
    const privado = (await db.collection('aportes_privado').doc(d.id).get()).data() || {};
    await descartar({ db, aporteId: d.id, uid: a.docenteUid, privado, motivo: 'vencida', ahoraMs, marca });
    await bucket.deleteFiles({ prefix: `aportes/${a.docenteUid}/${d.id}/` }).catch(() => {});
    descartados++;
  }
  return descartados;
}

module.exports = { limpiarVencidas };
