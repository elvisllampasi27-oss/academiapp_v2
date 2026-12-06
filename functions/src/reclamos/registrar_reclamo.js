'use strict';

/**
 * Libro de Reclamaciones virtual (D.S. 011-2011-PCM y sus cambios): la hoja
 * se llena en sinchi-165c8.web.app/libro-de-reclamaciones/, sin cuenta.
 *
 * - Cada hoja recibe un número correlativo por año (LR-2026-000001) en una
 *   transacción, y se guarda en reclamos/{numero} con la fecha límite de
 *   respuesta (15 días hábiles).
 * - La constancia se envía al correo del consumidor y una copia a Sinchi
 *   (Gmail con contraseña de aplicación, secreto CORREO_CLAVE_APP). Si el
 *   secreto aún dice «pendiente», la hoja se guarda igual y la página pide
 *   guardar la constancia en pantalla.
 * - Sin sesión: se limita a 5 hojas por hora por conexión y hay un campo
 *   trampa para robots.
 */

const crypto = require('crypto');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');

const CORREO_CLAVE_APP = defineSecret('CORREO_CLAVE_APP');

const PROVEEDOR = {
  nombreComercial: 'Sinchi',
  razonSocial: 'LLAMPASI ESPINO ELVIS BRAYAN',
  ruc: '10705212631',
  direccion: 'Huamanga, Ayacucho, Perú',
  correo: 'elbrayanllampasiespino@gmail.com',
};

const HORA_MS = 60 * 60 * 1000;
const DIA_MS = 24 * HORA_MS;
const LIMA_MS = -5 * HORA_MS;
const MAX_POR_HORA = 5;

const TIPOS = ['reclamo', 'queja'];
const DOCUMENTOS = ['DNI', 'CE', 'Pasaporte'];
const BIENES = ['servicio', 'producto'];
const CORREO_RE = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,}$/;

function texto(valor, min, max) {
  if (typeof valor !== 'string') return null;
  const t = valor.trim().replace(/\s+/g, ' ');
  return t.length >= min && t.length <= max ? t : null;
}

function largo(valor, min, max) {
  if (typeof valor !== 'string') return null;
  const t = valor.trim();
  return t.length >= min && t.length <= max ? t : null;
}

/** Revisa la hoja y devuelve solo lo permitido; lanza invalid-argument si falta algo. */
function validarHoja(d) {
  if (!d || typeof d !== 'object') throw new HttpsError('invalid-argument', 'Faltan los datos de la hoja.');
  const error = (campo) => {
    throw new HttpsError('invalid-argument', `Revisa el campo: ${campo}.`);
  };

  const tipo = TIPOS.includes(d.tipo) ? d.tipo : error('reclamo o queja');
  const nombre = texto(d.nombre, 3, 120) || error('nombre completo');
  const tipoDocumento = DOCUMENTOS.includes(d.tipoDocumento) ? d.tipoDocumento : error('tipo de documento');
  const documento = typeof d.documento === 'string' && /^[A-Za-z0-9-]{6,15}$/.test(d.documento.trim())
    ? d.documento.trim().toUpperCase()
    : error('número de documento');
  if (tipoDocumento === 'DNI' && !/^\d{8}$/.test(documento)) error('número de DNI (8 dígitos)');
  const domicilio = texto(d.domicilio, 5, 200) || error('domicilio');
  const telefono = typeof d.telefono === 'string' && /^\+?[\d\s-]{6,20}$/.test(d.telefono.trim())
    ? d.telefono.trim()
    : error('teléfono');
  const correo = typeof d.correo === 'string' && CORREO_RE.test(d.correo.trim())
    ? d.correo.trim().toLowerCase()
    : error('correo');

  const menor = d.menor === true;
  const apoderado = menor ? (texto(d.apoderado, 3, 120) || error('nombre del padre, madre o apoderado')) : null;

  const bien = BIENES.includes(d.bien) ? d.bien : error('producto o servicio');
  const descripcion = texto(d.descripcion, 3, 200) || error('descripción del producto o servicio');
  let monto = null;
  if (d.monto !== undefined && d.monto !== null && d.monto !== '') {
    const m = Number(d.monto);
    if (!Number.isFinite(m) || m < 0 || m > 100000) error('monto reclamado');
    monto = Math.round(m * 100) / 100;
  }
  const detalle = largo(d.detalle, 10, 3000) || error('detalle');
  const pedido = largo(d.pedido, 5, 1000) || error('pedido');
  if (d.aceptaPrivacidad !== true) error('aceptación de la política de privacidad');

  return {
    tipo, nombre, tipoDocumento, documento, domicilio, telefono, correo,
    menor, apoderado, bien, descripcion, monto, detalle, pedido,
  };
}

/** Fecha de Lima (YYYY-MM-DD) de un instante. */
function fechaLima(ms) {
  return new Date(ms + LIMA_MS).toISOString().slice(0, 10);
}

/**
 * Día límite de respuesta: [dias] días hábiles (lunes a viernes) contados
 * desde el día siguiente al registro, en hora de Lima. Los feriados no se
 * descuentan: así la fecha nunca queda después del plazo legal.
 */
function fechaLimite(ms, dias = 15) {
  let d = new Date(`${fechaLima(ms)}T12:00:00Z`);
  let contados = 0;
  while (contados < dias) {
    d = new Date(d.getTime() + DIA_MS);
    const dia = d.getUTCDay();
    if (dia !== 0 && dia !== 6) contados++;
  }
  return d.toISOString().slice(0, 10);
}

function numeroHoja(anio, n) {
  return `LR-${anio}-${String(n).padStart(6, '0')}`;
}

function huellaConexion(ip) {
  return crypto.createHash('sha256').update(`reclamos:${ip || 'sin-ip'}`).digest('hex').slice(0, 32);
}

/** Texto plano de la constancia (para el correo y el registro). */
function constancia(numero, hoja, fecha, limite) {
  const fila = (k, v) => `${k}: ${v}`;
  return [
    `LIBRO DE RECLAMACIONES · HOJA ${numero}`,
    fila('Fecha', fecha),
    '',
    `${PROVEEDOR.nombreComercial} · ${PROVEEDOR.razonSocial} · RUC ${PROVEEDOR.ruc}`,
    PROVEEDOR.direccion,
    '',
    '1. Consumidor',
    fila('Nombre', hoja.nombre),
    fila(hoja.tipoDocumento, hoja.documento),
    fila('Domicilio', hoja.domicilio),
    fila('Teléfono', hoja.telefono),
    fila('Correo', hoja.correo),
    hoja.menor ? fila('Padre, madre o apoderado', hoja.apoderado) : null,
    '',
    '2. Bien contratado',
    fila(hoja.bien === 'servicio' ? 'Servicio' : 'Producto', hoja.descripcion),
    fila('Monto reclamado', hoja.monto == null ? '—' : `S/ ${hoja.monto.toFixed(2)}`),
    '',
    `3. ${hoja.tipo === 'reclamo' ? 'Reclamo' : 'Queja'}`,
    fila('Detalle', hoja.detalle),
    fila('Pedido', hoja.pedido),
    '',
    `Responderemos por escrito a tu correo a más tardar el ${limite} (15 días hábiles).`,
    'La formulación del reclamo no impide acudir a otras vías de solución de controversias ni es requisito previo para interponer una denuncia ante el INDECOPI.',
  ].filter((l) => l !== null).join('\n');
}

async function registrar(request, { db, ahoraMs, enviarCorreo, ip }) {
  const datos = request.data || {};
  // Campo trampa: las personas no lo ven; los robots lo llenan.
  if (typeof datos.sitio === 'string' && datos.sitio.trim() !== '') {
    throw new HttpsError('invalid-argument', 'No se pudo registrar la hoja.');
  }
  const hoja = validarHoja(datos);

  const anio = fechaLima(ahoraMs).slice(0, 4);
  const contadorRef = db.collection('contadores').doc(`reclamos_${anio}`);
  const limiteRef = db.collection('limites_reclamos').doc(huellaConexion(ip));
  const hora = Math.floor(ahoraMs / HORA_MS);
  const fecha = fechaLima(ahoraMs);
  const limite = fechaLimite(ahoraMs);

  const numero = await db.runTransaction(async (tx) => {
    const [contador, uso] = [await tx.get(contadorRef), await tx.get(limiteRef)];
    const u = uso.exists ? uso.data() : null;
    const enEstaHora = u && u.hora === hora ? u.cantidad : 0;
    if (enEstaHora >= MAX_POR_HORA) {
      throw new HttpsError('resource-exhausted', 'Ya enviaste varias hojas. Inténtalo en una hora o escríbenos por WhatsApp.');
    }
    const n = (contador.exists ? contador.data().ultimo || 0 : 0) + 1;
    const id = numeroHoja(anio, n);
    tx.set(contadorRef, { ultimo: n }, { merge: true });
    tx.set(limiteRef, { hora, cantidad: enEstaHora + 1 });
    tx.set(db.collection('reclamos').doc(id), {
      ...hoja,
      numero: id,
      fecha,
      creadoEnMs: ahoraMs,
      respuestaHasta: limite,
      estado: 'pendiente',
      respuesta: null,
      correoEnviado: false,
    });
    return id;
  });

  let correoEnviado = false;
  try {
    correoEnviado = await enviarCorreo({
      para: hoja.correo,
      asunto: `Sinchi · Constancia de tu ${hoja.tipo} ${numero}`,
      cuerpo: constancia(numero, hoja, fecha, limite),
    });
  } catch (e) {
    logger.error('No se pudo enviar la constancia del reclamo', { numero, mensaje: e.message });
  }
  if (correoEnviado) {
    await db.collection('reclamos').doc(numero).set({ correoEnviado: true }, { merge: true });
  }

  return { numero, fecha, respuestaHasta: limite, correoEnviado, proveedor: PROVEEDOR };
}

/** Envía la constancia al consumidor con copia a Sinchi. Sin clave real, no envía. */
function enviarConGmail(clave) {
  return async ({ para, asunto, cuerpo }) => {
    if (!clave || clave.trim().length < 16) return false; // «pendiente»
    const nodemailer = require('nodemailer');
    const transporte = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: PROVEEDOR.correo, pass: clave.replace(/\s+/g, '') },
    });
    await transporte.sendMail({
      from: `Sinchi <${PROVEEDOR.correo}>`,
      to: para,
      bcc: PROVEEDOR.correo,
      subject: asunto,
      text: cuerpo,
    });
    return true;
  };
}

const registrarReclamo = onCall({ secrets: [CORREO_CLAVE_APP], maxInstances: 2 }, (request) => registrar(request, {
  db: admin.firestore(),
  ahoraMs: Date.now(),
  enviarCorreo: enviarConGmail(CORREO_CLAVE_APP.value()),
  ip: request.rawRequest && request.rawRequest.ip,
}));

module.exports = {
  registrarReclamo,
  registrar,
  validarHoja,
  fechaLimite,
  numeroHoja,
  constancia,
  enviarConGmail,
  PROVEEDOR,
};
