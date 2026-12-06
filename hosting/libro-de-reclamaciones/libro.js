// Libro de Reclamaciones: envía la hoja a la función registrarReclamo, que
// le da su número, la guarda y manda la constancia al correo. La
// configuración de Firebase la da el propio Hosting (/__/firebase/init.json).
import { initializeApp } from 'https://www.gstatic.com/firebasejs/13.3.0/firebase-app.js';
import { getFunctions, httpsCallable } from 'https://www.gstatic.com/firebasejs/13.3.0/firebase-functions.js';

const $ = (id) => document.getElementById(id);
const formulario = $('hoja');

const fechaHoy = new Date().toLocaleDateString('es-PE', {
  day: 'numeric', month: 'long', year: 'numeric', timeZone: 'America/Lima',
});
$('hoy').textContent = fechaHoy;

$('menor').addEventListener('change', (e) => {
  $('caja-apoderado').hidden = !e.target.checked;
});

function mostrarError(texto) {
  $('error').textContent = texto;
  $('error').hidden = !texto;
}

/** Revisa en el navegador lo mismo que revisa el servidor, para avisar antes. */
function revisar(d) {
  if (d.nombre.trim().length < 3) return 'Escribe tu nombre completo.';
  if (d.tipoDocumento === 'DNI' && !/^\d{8}$/.test(d.documento.trim())) return 'El DNI tiene 8 dígitos.';
  if (!/^[A-Za-z0-9-]{6,15}$/.test(d.documento.trim())) return 'Revisa el número de documento.';
  if (d.domicilio.trim().length < 5) return 'Escribe tu domicilio.';
  if (!/^\+?[\d\s-]{6,20}$/.test(d.telefono.trim())) return 'Revisa tu teléfono.';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(d.correo.trim())) return 'Revisa tu correo: ahí te llega la constancia.';
  if (d.menor && d.apoderado.trim().length < 3) return 'Escribe el nombre de tu padre, madre o apoderado.';
  if (d.descripcion.trim().length < 3) return 'Describe lo que contrataste.';
  if (d.detalle.trim().length < 10) return 'Cuéntanos con más detalle qué pasó.';
  if (d.pedido.trim().length < 5) return 'Escribe qué nos pides.';
  if (!d.aceptaPrivacidad) return 'Marca la casilla de la política de privacidad.';
  return '';
}

let registrar = null;
async function funcion() {
  if (registrar) return registrar;
  const respuesta = await fetch('/__/firebase/init.json');
  const app = initializeApp(await respuesta.json());
  registrar = httpsCallable(getFunctions(app, 'us-central1'), 'registrarReclamo');
  return registrar;
}

formulario.addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const f = new FormData(formulario);
  const datos = {
    tipo: f.get('tipo'),
    nombre: f.get('nombre') || '',
    tipoDocumento: f.get('tipoDocumento'),
    documento: f.get('documento') || '',
    domicilio: f.get('domicilio') || '',
    telefono: f.get('telefono') || '',
    correo: f.get('correo') || '',
    menor: f.get('menor') === 'on',
    apoderado: f.get('apoderado') || '',
    bien: f.get('bien'),
    descripcion: f.get('descripcion') || '',
    monto: f.get('monto') || null,
    detalle: f.get('detalle') || '',
    pedido: f.get('pedido') || '',
    aceptaPrivacidad: f.get('aceptaPrivacidad') === 'on',
    sitio: f.get('sitio') || '',
  };
  const problema = revisar(datos);
  mostrarError(problema);
  if (problema) return;

  const boton = $('enviar');
  boton.disabled = true;
  boton.textContent = 'Enviando…';
  try {
    const { data } = await (await funcion())(datos);
    mostrarConstancia(datos, data);
  } catch (error) {
    const codigo = (error && error.code) || '';
    mostrarError(codigo.startsWith('functions/') && codigo !== 'functions/internal' && error.message
      ? error.message
      : 'No se pudo enviar. Revisa tu conexión e inténtalo otra vez, o escríbenos por WhatsApp al 908 382 038.');
    boton.disabled = false;
    boton.textContent = 'Enviar hoja';
  }
});

function mostrarConstancia(d, r) {
  const monto = d.monto ? `S/ ${Number(d.monto).toFixed(2)}` : '—';
  const limite = new Date(`${r.respuestaHasta}T12:00:00Z`).toLocaleDateString('es-PE', {
    day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC',
  });
  $('numero').textContent = r.numero;
  $('aviso-correo').textContent = r.correoEnviado
    ? `Te enviamos esta constancia a ${d.correo}. Te responderemos por escrito a más tardar el ${limite}.`
    : `Guarda o imprime esta constancia. Te responderemos por escrito a ${d.correo} a más tardar el ${limite}.`;
  $('detalle-constancia').textContent = [
    `Fecha: ${fechaHoy}`,
    `Proveedor: Sinchi · Llampasi Espino Elvis Brayan · RUC 10705212631`,
    '',
    `Nombre: ${d.nombre.trim()}`,
    `${d.tipoDocumento}: ${d.documento.trim().toUpperCase()}`,
    `Domicilio: ${d.domicilio.trim()}`,
    `Teléfono: ${d.telefono.trim()} · Correo: ${d.correo.trim()}`,
    d.menor ? `Padre, madre o apoderado: ${d.apoderado.trim()}` : null,
    '',
    `${d.bien === 'servicio' ? 'Servicio' : 'Producto'}: ${d.descripcion.trim()} · Monto reclamado: ${monto}`,
    `${d.tipo === 'reclamo' ? 'Reclamo' : 'Queja'}: ${d.detalle.trim()}`,
    `Pedido: ${d.pedido.trim()}`,
  ].filter((l) => l !== null).join('\n');
  formulario.hidden = true;
  $('constancia').hidden = false;
  $('constancia').scrollIntoView({ behavior: 'smooth' });
}

$('imprimir').addEventListener('click', () => window.print());
