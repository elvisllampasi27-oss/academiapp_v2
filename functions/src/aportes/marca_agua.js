'use strict';

/**
 * Descargas con marca de agua (parte 5b). Al publicar un PDF o unas fotos,
 * el servidor arma un solo PDF con «Sinchi · <docente>» en cada página y lo
 * deja junto a los originales como `descarga.pdf`. El alumno descarga ese
 * archivo, nunca el original.
 */
const { PDFDocument, StandardFonts, degrees, rgb } = require('pdf-lib');

const NOMBRE_DESCARGA = 'descarga.pdf';

/** Lo que se lee en la marca, sin tildes (la fuente estándar no las tiene). */
function textoMarca(docenteNombre) {
  const limpio = String(docenteNombre || 'Docente')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/[^\x20-\x7E]/g, '')
    .trim()
    .slice(0, 60);
  return `Sinchi - ${limpio || 'Docente'}`;
}

/** Marca grande en diagonal (suave) y una línea abajo. */
function marcarPagina(pagina, fuente, texto) {
  const { width, height } = pagina.getSize();
  const lado = Math.min(width, height);
  const grande = Math.max(14, Math.round(lado / 14));
  const ancho = fuente.widthOfTextAtSize(texto, grande);
  pagina.drawText(texto, {
    x: width / 2 - (ancho / 2) * Math.SQRT1_2,
    y: height / 2 - (ancho / 2) * Math.SQRT1_2,
    size: grande,
    font: fuente,
    color: rgb(0.5, 0.5, 0.5),
    opacity: 0.22,
    rotate: degrees(45),
  });
  const chico = Math.max(7, Math.round(lado / 60));
  pagina.drawText(`Descargado de la app ${texto}`, {
    x: 12,
    y: 10,
    size: chico,
    font: fuente,
    color: rgb(0.4, 0.4, 0.4),
    opacity: 0.6,
  });
}

/**
 * [archivos]: [{ bytes, tipo }] (tipo = contentType). Un PDF se marca página
 * por página; las fotos JPG o PNG se vuelven una página cada una. Las fotos
 * de otro formato se saltan. Devuelve null si no quedó ninguna página.
 */
async function armarDescarga({ tipo, archivos, docenteNombre }) {
  const texto = textoMarca(docenteNombre);
  let doc;
  if (tipo === 'pdf') {
    doc = await PDFDocument.load(archivos[0].bytes, { ignoreEncryption: true });
  } else {
    doc = await PDFDocument.create();
    for (const { bytes, tipo: contenido } of archivos) {
      let imagen;
      if (contenido === 'image/jpeg') imagen = await doc.embedJpg(bytes);
      else if (contenido === 'image/png') imagen = await doc.embedPng(bytes);
      else continue;
      const pagina = doc.addPage([imagen.width, imagen.height]);
      pagina.drawImage(imagen, { x: 0, y: 0, width: imagen.width, height: imagen.height });
    }
  }
  if (doc.getPageCount() === 0) return null;
  const fuente = await doc.embedFont(StandardFonts.HelveticaBold);
  for (const pagina of doc.getPages()) marcarPagina(pagina, fuente, texto);
  doc.setProducer('Sinchi');
  return Buffer.from(await doc.save());
}

/**
 * Cuando un PDF o unas fotos pasan a «aprobada» por primera vez (o se
 * vuelven a publicar sin descarga), arma `descarga.pdf`. Si algo falla,
 * deja `descargaError` para verlo en el panel y no reintenta en bucle.
 */
async function prepararDescarga({ db, bucket, aporteId, antes, despues }) {
  if (!despues || despues.estado !== 'aprobada') return 'no-publicado';
  if (despues.tipo !== 'pdf' && despues.tipo !== 'fotos') return 'video';
  if (despues.descargaLista) return 'ya-lista';
  if (antes && antes.estado === 'aprobada') return 'sin-cambio';

  const privado = await db.collection('aportes_privado').doc(aporteId).get();
  const rutas = (privado.exists && privado.data().rutas) || [];
  const refAporte = db.collection('aportes').doc(aporteId);
  try {
    const archivos = [];
    for (const ruta of rutas) {
      const archivo = bucket.file(ruta);
      const [[bytes], [meta]] = await Promise.all([archivo.download(), archivo.getMetadata()]);
      archivos.push({ bytes, tipo: meta.contentType });
    }
    const pdf = await armarDescarga({
      tipo: despues.tipo,
      archivos,
      docenteNombre: despues.docenteNombre,
    });
    if (!pdf) throw new Error('Sin páginas que marcar.');
    const destino = `aportes/${despues.docenteUid}/${aporteId}/${NOMBRE_DESCARGA}`;
    await bucket.file(destino).save(pdf, {
      contentType: 'application/pdf',
      metadata: {
        contentDisposition: `attachment; filename="sinchi-${aporteId.slice(0, 8)}.pdf"`,
      },
    });
    await refAporte.set({ descargaLista: true, descargaError: null }, { merge: true });
    return 'lista';
  } catch (e) {
    await refAporte.set({ descargaLista: false, descargaError: String(e.message || e).slice(0, 200) }, { merge: true });
    return 'error';
  }
}

module.exports = { NOMBRE_DESCARGA, textoMarca, armarDescarga, prepararDescarga };
