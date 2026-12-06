'use strict';

/**
 * Pruebas de firestore.rules: las reglas son la barrera real de seguridad
 * (el panel y algunas pantallas escriben directo en Firestore).
 *
 *   cd reglas && npm install && npm test
 *
 * Usa el emulador de Firestore (no toca la base real).
 */
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp, writeBatch, increment, Timestamp, collection, query, where, getDocs } = require('firebase/firestore');

let entorno;

const alumno = () => entorno.authenticatedContext('alumno', { email: 'a@b.pe' }).firestore();
const otro = () => entorno.authenticatedContext('otro', { email: 'o@b.pe' }).firestore();
const admin = () => entorno.authenticatedContext('jefe', { admin: true }).firestore();
const anonimo = () => entorno.unauthenticatedContext().firestore();

const perfil = {
  correo: 'a@b.pe',
  nombre: 'Ana',
  rol: 'estudiante',
  estado: 'activo',
  fechaCreacion: new Date('2026-10-01'),
  carreraPostulada: 'Derecho',
};

test.before(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-academiapp',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

test.after(async () => {
  await entorno.cleanup();
});

test.beforeEach(async () => {
  await entorno.clearFirestore();
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'usuarios/alumno'), perfil);
    await setDoc(doc(db, 'claves_preguntas/p1'), { opcionCorrectaId: 'a' });
    await setDoc(doc(db, 'claves_examen/e1__p001'), { opcionCorrectaId: 'b' });
    await setDoc(doc(db, 'preguntas_examen/e1__p001'), { examenId: 'e1', enunciado: '¿?' });
    await setDoc(doc(db, 'simulacros/s1'), { usuarioId: 'alumno', estado: 'en_curso' });
    await setDoc(doc(db, 'matriculas/m1'), { usuarioId: 'alumno', estado: 'activa' });
  });
});

test('perfil: crea el suyo como estudiante activo y nada más', async () => {
  await assertSucceeds(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'o@b.pe' }));
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, rol: 'admin' }));
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, plan: 'premium' }));
  await assertFails(setDoc(doc(otro(), 'usuarios/alumno'), perfil));
});

test('perfil: el correo es el de su cuenta y el nombre tiene un largo razonable', async () => {
  // Con otro correo, no (así nadie se hace pasar por otro en el panel).
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'a@b.pe' }));
  // Mayúsculas distintas sí: es el mismo correo.
  await assertSucceeds(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'O@B.pe' }));
  await entorno.clearFirestore();
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'o@b.pe', nombre: '' }));
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'o@b.pe', nombre: 'x'.repeat(81) }));
  await assertFails(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'o@b.pe', carreraPostulada: 'x'.repeat(121) }));
  await assertSucceeds(setDoc(doc(otro(), 'usuarios/otro'), { ...perfil, correo: 'o@b.pe', carreraPostulada: null }));
});

test('perfil: al cambiar el nombre también se revisa el largo', async () => {
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { nombre: 'x'.repeat(81) }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { nombre: 42 }));
  // Un perfil viejo con un nombre largo igual registra su actividad.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'usuarios/alumno'), { nombre: 'x'.repeat(200) });
  });
  await assertSucceeds(updateDoc(doc(alumno(), 'usuarios/alumno'), { ultimaActividad: serverTimestamp() }));
});

test('perfil: cambia su nombre, pero no su plan, rol ni estado', async () => {
  await assertSucceeds(updateDoc(doc(alumno(), 'usuarios/alumno'), { nombre: 'Ana Q.' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { plan: 'premium' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { rol: 'admin' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { estado: 'suspendido' }));
});

test('perfil: elige su avatar, solo entre los animales de la app', async () => {
  await assertSucceeds(updateDoc(doc(alumno(), 'usuarios/alumno'), { avatar: 'colibri' }));
  await assertSucceeds(updateDoc(doc(alumno(), 'usuarios/alumno'), { avatar: 'condor' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { avatar: 'dragon' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { avatar: 42 }));
  await assertFails(updateDoc(doc(otro(), 'usuarios/alumno'), { avatar: 'llama' }));
});

test('perfil: la última actividad solo con la hora del servidor', async () => {
  await assertSucceeds(updateDoc(doc(alumno(), 'usuarios/alumno'), { ultimaActividad: serverTimestamp() }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { ultimaActividad: new Date('2030-01-01') }));
});

test('perfil: nadie lee el de otro, salvo el administrador', async () => {
  await assertSucceeds(getDoc(doc(alumno(), 'usuarios/alumno')));
  await assertFails(getDoc(doc(otro(), 'usuarios/alumno')));
  await assertFails(getDoc(doc(anonimo(), 'usuarios/alumno')));
  await assertSucceeds(getDoc(doc(admin(), 'usuarios/alumno')));
});

test('claves: el estudiante nunca las lee', async () => {
  await assertFails(getDoc(doc(alumno(), 'claves_preguntas/p1')));
  await assertFails(getDoc(doc(alumno(), 'claves_examen/e1__p001')));
});

test('examenes: el estudiante lee preguntas; solo el admin edita preguntas y claves', async () => {
  await assertSucceeds(getDoc(doc(alumno(), 'preguntas_examen/e1__p001')));
  await assertFails(setDoc(doc(alumno(), 'preguntas_examen/e1__p001'), { enunciado: 'x' }));
  await assertFails(setDoc(doc(alumno(), 'claves_examen/e1__p001'), { opcionCorrectaId: 'a' }));
  await assertSucceeds(setDoc(doc(admin(), 'preguntas_examen/e1__p001'), { enunciado: 'x' }));
  await assertSucceeds(getDoc(doc(admin(), 'claves_examen/e1__p001')));
  await assertSucceeds(setDoc(doc(admin(), 'claves_examen/e1__p001'), { opcionCorrectaId: 'c' }));
});

test('progreso de la clase: cada uno el suyo y con su id', async () => {
  const datos = (usuarioId) => ({
    usuarioId, versionId: 'version-1', temaId: 'algebra-02',
    tramos: [0, 30], duracion: 100, completada: false,
  });
  await assertSucceeds(setDoc(doc(alumno(), 'progreso_clases/alumno__version-1__algebra-02'), datos('alumno')));
  await assertFails(setDoc(doc(alumno(), 'progreso_clases/otro__version-1__algebra-02'), datos('otro')));
  await assertFails(setDoc(doc(alumno(), 'progreso_clases/alumno__version-1__fisica-01'), datos('alumno')));
  await assertSucceeds(getDoc(doc(alumno(), 'progreso_clases/alumno__version-1__algebra-02')));
  await assertFails(getDoc(doc(otro(), 'progreso_clases/alumno__version-1__algebra-02')));
});

test('lo que escribe el servidor no lo escribe el estudiante', async () => {
  const db = alumno();
  await assertFails(setDoc(doc(db, 'matriculas/m2'), { usuarioId: 'alumno', estado: 'activa' }));
  await assertFails(setDoc(doc(db, 'evidencias/x'), { usuarioId: 'alumno' }));
  await assertFails(setDoc(doc(db, 'intentos_evaluacion/x'), { usuarioId: 'alumno' }));
  await assertFails(setDoc(doc(db, 'uso_tutor/alumno__2026-11-01'), { consultas: 0 }));
  await assertFails(updateDoc(doc(db, 'simulacros/s1'), { estado: 'completado' }));
});

test('simulacros y matriculas: cada uno lee solo los suyos', async () => {
  await assertSucceeds(getDoc(doc(alumno(), 'simulacros/s1')));
  await assertFails(getDoc(doc(otro(), 'simulacros/s1')));
  await assertSucceeds(getDoc(doc(alumno(), 'matriculas/m1')));
  await assertFails(getDoc(doc(otro(), 'matriculas/m1')));
});

test('colecciones no declaradas quedan cerradas', async () => {
  await assertFails(getDoc(doc(alumno(), 'cualquier_cosa/x')));
  await assertFails(setDoc(doc(admin(), 'cualquier_cosa/x'), { a: 1 }));
});

test('matriculas: solo el administrador las crea y cambia; nadie las borra', async () => {
  const nueva = { usuarioId: 'alumno', versionId: 'v1', estado: 'activa' };
  await assertSucceeds(setDoc(doc(admin(), 'matriculas/m2'), nueva));
  await assertSucceeds(updateDoc(doc(admin(), 'matriculas/m1'), { estado: 'suspendida' }));
  await assertSucceeds(getDoc(doc(admin(), 'matriculas/m1')));
  await assertFails(deleteDoc(doc(admin(), 'matriculas/m1')));
});

test('registro del panel: solo se agrega, con el admin y la hora reales', async () => {
  const accion = { tipo: 'matricula', descripcion: 'Matriculó a Ana', adminUid: 'jefe', fecha: serverTimestamp() };
  await assertSucceeds(setDoc(doc(admin(), 'registro_admin/r1'), accion));
  await assertFails(setDoc(doc(admin(), 'registro_admin/r2'), { ...accion, adminUid: 'otro' }));
  await assertFails(setDoc(doc(admin(), 'registro_admin/r3'), { ...accion, fecha: new Date('2020-01-01') }));
  await assertFails(updateDoc(doc(admin(), 'registro_admin/r1'), { descripcion: 'x' }));
  await assertFails(getDoc(doc(alumno(), 'registro_admin/r1')));
});

test('el administrador lee el avance de cualquier estudiante', async () => {
  await assertSucceeds(getDoc(doc(admin(), 'simulacros/s1')));
  await assertSucceeds(getDoc(doc(admin(), 'progreso_clases/alumno__version-1__algebra-02')));
});

const pagoYape = {
  usuarioId: 'alumno', nombre: 'Ana', correo: 'a@b.pe', monto: 29,
  metodo: 'yape', operacion: '0045812', estado: 'pendiente',
};

test('pagos: el estudiante registra el suyo como pendiente', async () => {
  const db = alumno();
  await assertSucceeds(setDoc(doc(db, 'pagos/yape__0045812'), { ...pagoYape, creadoEn: serverTimestamp() }));
  // Otro no puede reclamar la misma operación.
  await assertFails(setDoc(doc(otro(), 'pagos/yape__0045812'), { ...pagoYape, usuarioId: 'otro', creadoEn: serverTimestamp() }));
  // Ni aprobarse solo, ni cambiar el id, ni a nombre de otro.
  await assertFails(setDoc(doc(db, 'pagos/yape__111111'), { ...pagoYape, operacion: '111111', estado: 'aprobado', creadoEn: serverTimestamp() }));
  await assertFails(setDoc(doc(db, 'pagos/yape__999999'), { ...pagoYape, operacion: '111111', creadoEn: serverTimestamp() }));
  await assertFails(setDoc(doc(db, 'pagos/yape__222222'), { ...pagoYape, operacion: '222222', usuarioId: 'otro', creadoEn: serverTimestamp() }));
  // Y no lo puede editar después.
  await assertFails(updateDoc(doc(db, 'pagos/yape__0045812'), { monto: 1 }));
  await assertFails(getDoc(doc(otro(), 'pagos/yape__0045812')));
});

const cupones = {
  'BECA-UNSCH': { tipo: 'premiumGratis', valor: 0, usos: 0, usosMaximos: 10, vence: null, activo: true },
  DESC50: { tipo: 'descuento', valor: 50, usos: 0, usosMaximos: null, vence: null, activo: true },
  APAGADA: { tipo: 'premiumGratis', valor: 0, usos: 0, usosMaximos: null, vence: null, activo: false },
  VENCIDA: { tipo: 'premiumGratis', valor: 0, usos: 0, usosMaximos: null, vence: new Date('2020-01-01'), activo: true },
  AGOTADA: { tipo: 'premiumGratis', valor: 0, usos: 3, usosMaximos: 3, vence: null, activo: true },
};

async function sembrarCupones() {
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    for (const [codigo, datos] of Object.entries(cupones)) {
      await setDoc(doc(ctx.firestore(), `cupones/${codigo}`), datos);
    }
  });
}

test('pagos: una beca es de monto 0, una por cupón y solo con un cupón de Premium gratis', async () => {
  await sembrarCupones();
  const beca = { usuarioId: 'alumno', nombre: 'Ana', correo: 'a@b.pe', monto: 0, metodo: 'beca', operacion: '', cupon: 'BECA-UNSCH', estado: 'pendiente', creadoEn: serverTimestamp() };
  const pedir = (cupon, extra = {}) => setDoc(
    doc(alumno(), `pagos/beca__alumno__${cupon}`),
    { ...beca, cupon, ...extra },
  );

  await assertSucceeds(pedir('BECA-UNSCH'));
  await assertFails(pedir('DESC50', { monto: 5 }));
  // Un cupón que no existe, uno de descuento, apagado, vencido o agotado: no.
  await assertFails(pedir('INVENTADA'));
  await assertFails(pedir('DESC50'));
  await assertFails(pedir('APAGADA'));
  await assertFails(pedir('VENCIDA'));
  await assertFails(pedir('AGOTADA'));
});

test('pagos: con Yape, el cupón (si viene) tiene que existir y estar vigente', async () => {
  await sembrarCupones();
  const conCupon = (operacion, cupon) => setDoc(
    doc(alumno(), `pagos/yape__${operacion}`),
    { ...pagoYape, operacion, monto: 15, cupon, creadoEn: serverTimestamp() },
  );

  await assertSucceeds(conCupon('3000001', 'DESC50'));
  await assertFails(conCupon('3000002', 'INVENTADO'));
  await assertFails(conCupon('3000003', 'VENCIDA'));
  await assertFails(conCupon('3000004', 'cupones/../DESC50'));
});

test('premium, cupones y configuración: solo el administrador los cambia', async () => {
  await assertSucceeds(updateDoc(doc(admin(), 'usuarios/alumno'), { premiumHasta: new Date('2027-01-30') }));
  await assertFails(updateDoc(doc(admin(), 'usuarios/alumno'), { rol: 'admin' }));
  await assertFails(updateDoc(doc(alumno(), 'usuarios/alumno'), { premiumHasta: new Date('2030-01-01') }));

  await assertSucceeds(setDoc(doc(admin(), 'cupones/BECA50'), { tipo: 'descuento', valor: 50, usos: 0, activo: true }));
  await assertSucceeds(getDoc(doc(alumno(), 'cupones/BECA50')));
  await assertFails(setDoc(doc(alumno(), 'cupones/GRATIS'), { tipo: 'premiumGratis', activo: true }));
  await assertFails(deleteDoc(doc(alumno(), 'cupones/BECA50')));
  await assertSucceeds(deleteDoc(doc(admin(), 'cupones/BECA50')));

  await assertSucceeds(setDoc(doc(admin(), 'config/academia'), { precio: 29 }));
  await assertSucceeds(getDoc(doc(alumno(), 'config/academia')));
  await assertFails(setDoc(doc(alumno(), 'config/academia'), { precio: 1 }));
});

test('interruptores de Aportes (config/funciones): los lee la app, solo el admin los cambia', async () => {
  await assertSucceeds(setDoc(doc(admin(), 'config/funciones'), { activo: false, soloAdmin: true, porcentaje: 0 }));
  await assertSucceeds(getDoc(doc(alumno(), 'config/funciones')));
  await assertFails(getDoc(doc(anonimo(), 'config/funciones')));
  await assertFails(setDoc(doc(alumno(), 'config/funciones'), { activo: true, soloAdmin: false, porcentaje: 100 }));
  await assertFails(updateDoc(doc(alumno(), 'config/funciones'), { porcentaje: 100 }));
  await assertFails(deleteDoc(doc(alumno(), 'config/funciones')));
});

test('versiones y temario: solo el administrador los crea y publica', async () => {
  const version = { codigo: 'c27', nombre: 'Ciclo 2027-I', estado: 'preparacion', fechaApertura: new Date('2027-03-01') };
  await assertSucceeds(setDoc(doc(admin(), 'versiones_academicas/c27'), version));
  await assertFails(setDoc(doc(alumno(), 'versiones_academicas/c28'), version));
  await assertFails(deleteDoc(doc(admin(), 'versiones_academicas/c27')));

  await assertSucceeds(setDoc(doc(admin(), 'publicaciones_version/c27'), { versionId: 'c27', temas: ['a1'] }));
  await assertSucceeds(setDoc(doc(admin(), 'publicaciones_temas/c27__a1'), { versionId: 'c27', temaId: 'a1', publicada: true }));
  await assertFails(setDoc(doc(alumno(), 'publicaciones_temas/c27__a2'), { versionId: 'c27', temaId: 'a2', publicada: true }));
  await assertSucceeds(setDoc(doc(admin(), 'curriculos/c27'), { versionId: 'c27', temas: [] }));
  await assertFails(setDoc(doc(alumno(), 'curriculos/c27'), { versionId: 'c27', temas: [] }));

  // Las claves de las prácticas: el administrador sí, el estudiante nunca.
  await assertSucceeds(getDoc(doc(admin(), 'claves_preguntas/p1')));
  await assertFails(getDoc(doc(alumno(), 'claves_preguntas/p1')));
});

test('material del tutor y material de los temas: solo el administrador', async () => {
  await assertSucceeds(setDoc(doc(admin(), 'material_tutor/v1__algebra-02'), { texto: 'Un polinomio…' }));
  await assertFails(getDoc(doc(alumno(), 'material_tutor/v1__algebra-02')));
  await assertSucceeds(setDoc(doc(admin(), 'recursos/v1__algebra-02__video-1'), { temaId: 'algebra-02', activo: true }));
  await assertFails(setDoc(doc(alumno(), 'recursos/v1__algebra-02__video-2'), { temaId: 'algebra-02', activo: true }));
  await assertSucceeds(setDoc(doc(admin(), 'claves_preguntas/v1__q__p01'), { opcionCorrectaId: 'a' }));
});

test('narraciones: las agrega el administrador; las lee quien tiene sesión', async () => {
  const narracion = { versionId: 'v1', temaId: 'lit-03', titulo: 'Paco Yunque', tipo: 'Cuento', url: 'https://x.pe/a.mp3' };
  await assertSucceeds(setDoc(doc(admin(), 'narraciones/n1'), narracion));
  await assertFails(setDoc(doc(alumno(), 'narraciones/n2'), narracion));
  await assertSucceeds(getDoc(doc(alumno(), 'narraciones/n1')));
  await assertFails(getDoc(doc(anonimo(), 'narraciones/n1')));
  await assertFails(deleteDoc(doc(alumno(), 'narraciones/n1')));
  await assertSucceeds(deleteDoc(doc(admin(), 'narraciones/n1')));
});

test('preguntas dentro de la clase: las escribe el administrador; las lee quien tiene sesión', async () => {
  const preguntas = { versionId: 'v1', temaId: 'alg-01', preguntas: [{ id: 'p1', segundo: 90, enunciado: '¿2+2?', opciones: [{ id: 'a', texto: '4' }, { id: 'b', texto: '5' }], correctaId: 'a' }] };
  await assertSucceeds(setDoc(doc(admin(), 'preguntas_video/v1__alg-01'), preguntas));
  await assertFails(setDoc(doc(alumno(), 'preguntas_video/v1__alg-01'), preguntas));
  await assertSucceeds(getDoc(doc(alumno(), 'preguntas_video/v1__alg-01')));
  await assertFails(getDoc(doc(anonimo(), 'preguntas_video/v1__alg-01')));
});

test('docentes: cada uno pide su cuenta; el administrador decide', async () => {
  const solicitud = {
    uid: 'alumno',
    nombre: 'Ana',
    correo: 'a@b.pe',
    celular: '987654321',
    cursos: 'Historia del Perú',
    enlaces: ['https://youtube.com/@ana'],
    mensaje: 'Enseño historia hace cinco años en Huamanga.',
    estado: 'pendiente',
    creadaEn: serverTimestamp(),
  };
  // A nombre de otro, ya aprobada, sin enlaces o mensaje corto: no.
  await assertFails(setDoc(doc(otro(), 'solicitudes_docente/alumno'), solicitud));
  await assertFails(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), { ...solicitud, estado: 'aprobada' }));
  await assertFails(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), { ...solicitud, enlaces: [] }));
  await assertFails(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), { ...solicitud, mensaje: 'Hola' }));
  await assertFails(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), { ...solicitud, celular: '12345' }));
  await assertSucceeds(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), solicitud));
  await assertFails(getDoc(doc(otro(), 'solicitudes_docente/alumno')));

  // Mientras está en revisión no la cambia; tampoco se aprueba solo.
  await assertFails(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), solicitud));
  await assertFails(setDoc(doc(alumno(), 'docentes/alumno'), { activo: true }));

  // El administrador no la aprueba: el alumno corrige y la vuelve a enviar.
  await assertSucceeds(updateDoc(doc(admin(), 'solicitudes_docente/alumno'), { estado: 'rechazada', motivo: 'El enlace no abre.' }));
  await assertSucceeds(setDoc(doc(alumno(), 'solicitudes_docente/alumno'), solicitud));

  await assertSucceeds(setDoc(doc(admin(), 'docentes/alumno'), { uid: 'alumno', activo: true }));
  await assertSucceeds(getDoc(doc(otro(), 'docentes/alumno')));
});

test('clases de docentes: solo un docente aprobado envía; un corazón por alumno', async () => {
  const profe = () => entorno.authenticatedContext('profe').firestore();
  const clase = {
    docenteUid: 'profe',
    docenteNombre: 'Ana',
    temaId: 'his-03',
    temaTitulo: 'Los incas',
    cursoNombre: 'Historia del Perú',
    titulo: 'El Tahuantinsuyo en 10 minutos',
    videoId: 'pRRaLT4H-9s',
    estado: 'pendiente',
    corazones: 0,
    creadaEn: serverTimestamp(),
  };

  // Sin cuenta de docente, no.
  await assertFails(setDoc(doc(profe(), 'clases_docente/c1'), clase));
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'docentes/profe'), { uid: 'profe', activo: true });
  });
  // Ya publicada, con corazones o con un video raro, tampoco.
  await assertFails(setDoc(doc(profe(), 'clases_docente/c1'), { ...clase, estado: 'aprobada' }));
  await assertFails(setDoc(doc(profe(), 'clases_docente/c1'), { ...clase, corazones: 99 }));
  await assertFails(setDoc(doc(profe(), 'clases_docente/c1'), { ...clase, videoId: 'x' }));
  await assertSucceeds(setDoc(doc(profe(), 'clases_docente/c1'), clase));

  // Sin publicar: la ve el docente, no los alumnos.
  await assertSucceeds(getDoc(doc(profe(), 'clases_docente/c1')));
  await assertFails(getDoc(doc(alumno(), 'clases_docente/c1')));
  await assertFails(updateDoc(doc(profe(), 'clases_docente/c1'), { estado: 'aprobada' }));
  await assertSucceeds(updateDoc(doc(admin(), 'clases_docente/c1'), { estado: 'aprobada' }));
  await assertSucceeds(getDoc(doc(alumno(), 'clases_docente/c1')));

  const corazon = (db, uid, n) => {
    const lote = writeBatch(db);
    lote.update(doc(db, 'clases_docente/c1'), { corazones: increment(n) });
    if (n > 0) {
      lote.set(doc(db, `clases_docente/c1/corazones/${uid}`), { creadoEn: serverTimestamp() });
    } else {
      lote.delete(doc(db, `clases_docente/c1/corazones/${uid}`));
    }
    return lote.commit();
  };

  await assertSucceeds(corazon(alumno(), 'alumno', 1));
  // Otra vez el mismo alumno, o subir de a 5: no.
  await assertFails(corazon(alumno(), 'alumno', 1));
  await assertFails(corazon(otro(), 'otro', 5));
  // Solo el contador, sin su corazón: no. Cambiar el título: no.
  await assertFails(updateDoc(doc(otro(), 'clases_docente/c1'), { corazones: increment(1) }));
  await assertFails(updateDoc(doc(otro(), 'clases_docente/c1'), { titulo: 'Otra cosa' }));
  // El corazón de otro no se toca.
  await assertFails(deleteDoc(doc(otro(), 'clases_docente/c1/corazones/alumno')));
  await assertSucceeds(corazon(alumno(), 'alumno', -1));
  // withSecurityRulesDisabled no devuelve lo que devuelve la función.
  let despues;
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    despues = (await getDoc(doc(ctx.firestore(), 'clases_docente/c1'))).data().corazones;
  });
  assert.equal(despues, 0);
});

test('en vivos: solo un docente aprobado programa; los alumnos ven los aprobados', async () => {
  const profe = () => entorno.authenticatedContext('profe').firestore();
  const inicio = new Date(Date.now() + 2 * 60 * 60 * 1000);
  inicio.setSeconds(0, 0);
  const minutos = (n) => Timestamp.fromDate(new Date(inicio.getTime() + n * 60 * 1000));
  const enVivo = {
    docenteUid: 'profe',
    docenteNombre: 'Ana',
    titulo: 'Repaso de los incas',
    plataforma: 'meet',
    enlace: 'https://meet.google.com/abc-defg-hij',
    inicio: Timestamp.fromDate(inicio),
    fin: minutos(60),
    duracionMinutos: 60,
    cursoNombre: 'Historia del Perú',
    estado: 'pendiente',
    creadoEn: serverTimestamp(),
  };

  // Sin cuenta de docente, no.
  await assertFails(setDoc(doc(profe(), 'en_vivos/v1'), enVivo));
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'docentes/profe'), { uid: 'profe', activo: true });
  });
  // Ya aprobado, con un fin que no cuadra, en el pasado o sin https: no.
  await assertFails(setDoc(doc(profe(), 'en_vivos/v1'), { ...enVivo, estado: 'aprobado' }));
  await assertFails(setDoc(doc(profe(), 'en_vivos/v1'), { ...enVivo, fin: minutos(600) }));
  await assertFails(setDoc(doc(profe(), 'en_vivos/v1'), {
    ...enVivo,
    inicio: Timestamp.fromDate(new Date(Date.now() - 60 * 60 * 1000)),
    fin: Timestamp.fromDate(new Date(Date.now())),
  }));
  await assertFails(setDoc(doc(profe(), 'en_vivos/v1'), { ...enVivo, enlace: 'http://meet.google.com/x' }));
  await assertSucceeds(setDoc(doc(profe(), 'en_vivos/v1'), enVivo));

  // Sin aprobar no lo ven los alumnos; el docente no se lo aprueba solo.
  await assertFails(getDoc(doc(alumno(), 'en_vivos/v1')));
  await assertFails(updateDoc(doc(profe(), 'en_vivos/v1'), { estado: 'aprobado' }));
  await assertSucceeds(updateDoc(doc(admin(), 'en_vivos/v1'), { estado: 'aprobado' }));
  await assertSucceeds(getDoc(doc(alumno(), 'en_vivos/v1')));

  await assertFails(deleteDoc(doc(alumno(), 'en_vivos/v1')));
  await assertSucceeds(deleteDoc(doc(profe(), 'en_vivos/v1')));
});

test('reportes: el estudiante manda el suyo como nuevo; el admin responde', async () => {
  const reporte = {
    usuarioId: 'alumno',
    nombre: 'Ana',
    correo: 'a@b.pe',
    tipo: 'preguntaExamen',
    mensaje: 'La clave no coincide con la solución.',
    contexto: { titulo: 'Exonerados 2025 · pregunta 3', examenId: 'e1', preguntaId: 'e1__p003' },
    estado: 'nuevo',
    creadoEn: serverTimestamp(),
  };
  await assertSucceeds(setDoc(doc(alumno(), 'reportes/r1'), reporte));
  // Otro estado, otro dueño, mensaje vacío, campo extra o tipo inventado: no.
  await assertFails(setDoc(doc(alumno(), 'reportes/r2'), { ...reporte, estado: 'resuelto' }));
  await assertFails(setDoc(doc(otro(), 'reportes/r3'), reporte));
  await assertFails(setDoc(doc(alumno(), 'reportes/r4'), { ...reporte, mensaje: 'x' }));
  await assertFails(setDoc(doc(alumno(), 'reportes/r5'), { ...reporte, respuesta: 'listo' }));
  await assertFails(setDoc(doc(alumno(), 'reportes/r6'), { ...reporte, tipo: 'spam' }));
  await assertSucceeds(setDoc(doc(alumno(), 'reportes/r8'), {
    ...reporte,
    tipo: 'aporte',
    contexto: { titulo: 'Aporte de Ana', aporteId: 'pub' },
  }));
  await assertFails(setDoc(doc(anonimo(), 'reportes/r7'), reporte));
  // Lo lee él y el admin; nadie más.
  await assertSucceeds(getDoc(doc(alumno(), 'reportes/r1')));
  await assertFails(getDoc(doc(otro(), 'reportes/r1')));
  await assertSucceeds(getDoc(doc(admin(), 'reportes/r1')));
  // El estudiante no se responde a sí mismo; el admin sí. Nadie borra.
  await assertFails(updateDoc(doc(alumno(), 'reportes/r1'), { estado: 'resuelto' }));
  await assertSucceeds(updateDoc(doc(admin(), 'reportes/r1'), { estado: 'resuelto', respuesta: 'Corregida.' }));
  await assertFails(deleteDoc(doc(admin(), 'reportes/r1')));
});

test('avisos: el estudiante lee solo los activos; el admin los maneja', async () => {
  const aviso = {
    titulo: 'El lunes no hay clase',
    mensaje: 'Feriado.',
    versionId: null,
    importante: false,
    activo: true,
    hasta: new Date('2026-11-10'),
    creadoEn: serverTimestamp(),
  };
  await assertSucceeds(setDoc(doc(admin(), 'avisos/a1'), aviso));
  await assertSucceeds(setDoc(doc(admin(), 'avisos/a2'), { ...aviso, activo: false }));
  // Campos de más o título vacío: no.
  await assertFails(setDoc(doc(admin(), 'avisos/a3'), { ...aviso, enlace: 'x' }));
  await assertFails(setDoc(doc(admin(), 'avisos/a4'), { ...aviso, titulo: '' }));
  // El estudiante no publica ni borra; lee el activo y no el pausado.
  await assertFails(setDoc(doc(alumno(), 'avisos/a5'), aviso));
  await assertSucceeds(getDoc(doc(alumno(), 'avisos/a1')));
  await assertFails(getDoc(doc(alumno(), 'avisos/a2')));
  await assertFails(getDoc(doc(anonimo(), 'avisos/a1')));
  await assertFails(deleteDoc(doc(alumno(), 'avisos/a1')));
  await assertSucceeds(deleteDoc(doc(admin(), 'avisos/a1')));
});

test('examen semanal: el estudiante no ve preguntas ni claves antes de tiempo', async () => {
  await assertSucceeds(setDoc(doc(admin(), 'examenes_semanales/v1__s01'), { titulo: 'Semana 1', estado: 'publicado' }));
  await assertSucceeds(setDoc(doc(admin(), 'preguntas_semanales/v1__s01__p001'), { examenId: 'v1__s01', enunciado: '¿?' }));
  await assertSucceeds(setDoc(doc(admin(), 'claves_semanales/v1__s01__p001'), { opcionCorrectaId: 'a' }));
  await assertFails(getDoc(doc(alumno(), 'examenes_semanales/v1__s01')));
  await assertFails(getDoc(doc(alumno(), 'preguntas_semanales/v1__s01__p001')));
  await assertFails(getDoc(doc(alumno(), 'claves_semanales/v1__s01__p001')));
  await assertFails(setDoc(doc(alumno(), 'preguntas_semanales/x'), { examenId: 'v1__s01' }));
});

test('aportes: la app solo lee; lo publicado lo ve cualquiera con sesión', async () => {
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'aportes/pub'), { docenteUid: 'profe', estado: 'aprobada', titulo: 'A' });
    await setDoc(doc(db, 'aportes/rev'), { docenteUid: 'profe', estado: 'pendiente', titulo: 'B' });
    await setDoc(doc(db, 'aportes_privado/rev'), { hash: 'x' });
    await setDoc(doc(db, 'aportes_docente/profe'), { pendientes: 1 });
    await setDoc(doc(db, 'aportes_global/2026-12-03'), { subidas: 1 });
    await setDoc(doc(db, 'aportes_hash/x'), { aporteId: 'rev' });
  });
  const profe = () => entorno.authenticatedContext('profe').firestore();

  // Leer: lo aprobado, cualquiera con sesión; lo demás, su docente y el admin.
  await assertSucceeds(getDoc(doc(alumno(), 'aportes/pub')));
  await assertFails(getDoc(doc(anonimo(), 'aportes/pub')));
  await assertFails(getDoc(doc(alumno(), 'aportes/rev')));
  await assertSucceeds(getDoc(doc(profe(), 'aportes/rev')));
  await assertSucceeds(getDoc(doc(admin(), 'aportes/rev')));

  // El scroll tiene que pedir solo lo aprobado.
  await assertSucceeds(getDocs(query(collection(alumno(), 'aportes'), where('estado', '==', 'aprobada'))));
  await assertFails(getDocs(collection(alumno(), 'aportes')));

  // Escribir: nadie desde la app, ni el docente ni el admin.
  await assertFails(setDoc(doc(profe(), 'aportes/nuevo'), { docenteUid: 'profe', estado: 'aprobada' }));
  await assertFails(updateDoc(doc(profe(), 'aportes/rev'), { estado: 'aprobada' }));
  await assertFails(updateDoc(doc(admin(), 'aportes/rev'), { estado: 'aprobada' }));
  await assertFails(deleteDoc(doc(profe(), 'aportes/rev')));

  // Lo del servidor.
  await assertFails(getDoc(doc(profe(), 'aportes_privado/rev')));
  await assertSucceeds(getDoc(doc(admin(), 'aportes_privado/rev')));
  await assertSucceeds(getDoc(doc(profe(), 'aportes_docente/profe')));
  await assertFails(getDoc(doc(alumno(), 'aportes_docente/profe')));
  await assertFails(setDoc(doc(profe(), 'aportes_docente/profe'), { pendientes: 0 }));
  await assertFails(getDoc(doc(profe(), 'aportes_global/2026-12-03')));
  await assertSucceeds(getDoc(doc(admin(), 'aportes_global/2026-12-03')));
  await assertFails(getDoc(doc(admin(), 'aportes_hash/x')));
});

test('aportes: me gusta, guardados y pedidos solo los escribe el servidor', async () => {
  await entorno.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    await setDoc(doc(db, 'aportes_marcas/alumno_pub'), { uid: 'alumno', aporteId: 'pub', guardado: true });
    await setDoc(doc(db, 'aportes_pedidos/p1'), { curso: 'Aritmética', tema: 'Regla de tres', pedidos: 2 });
    await setDoc(doc(db, 'aportes_pedidos_alumnos/p1_alumno'), { uid: 'alumno', pedidoId: 'p1' });
  });

  await assertSucceeds(getDoc(doc(alumno(), 'aportes_marcas/alumno_pub')));
  await assertSucceeds(getDocs(query(
    collection(alumno(), 'aportes_marcas'),
    where('uid', '==', 'alumno'),
    where('guardado', '==', true),
  )));
  await assertFails(getDoc(doc(otro(), 'aportes_marcas/alumno_pub')));
  await assertFails(setDoc(doc(alumno(), 'aportes_marcas/alumno_x'), { uid: 'alumno', meGusta: true }));

  // El tope diario lo anota el propio alumno, con solo esos dos campos.
  await assertSucceeds(setDoc(doc(alumno(), 'aportes_vistas/alumno'), { dia: '2026-12-04', vistas: 3 }));
  await assertSucceeds(getDoc(doc(alumno(), 'aportes_vistas/alumno')));
  await assertFails(setDoc(doc(alumno(), 'aportes_vistas/otro'), { dia: '2026-12-04', vistas: 3 }));
  await assertFails(setDoc(doc(alumno(), 'aportes_vistas/alumno'), { dia: '2026-12-04', vistas: 3, premium: true }));
  await assertFails(getDoc(doc(otro(), 'aportes_vistas/alumno')));

  // «No me interesa este docente»: solo su lista.
  await assertSucceeds(setDoc(doc(alumno(), 'aportes_ocultos/alumno'), { docentes: ['ana'] }));
  await assertFails(setDoc(doc(alumno(), 'aportes_ocultos/alumno'), { docentes: ['ana'], extra: 1 }));
  await assertFails(setDoc(doc(alumno(), 'aportes_ocultos/otro'), { docentes: ['ana'] }));
  await assertFails(getDoc(doc(otro(), 'aportes_ocultos/alumno')));

  await assertSucceeds(getDoc(doc(otro(), 'aportes_pedidos/p1')));
  await assertFails(updateDoc(doc(alumno(), 'aportes_pedidos/p1'), { pedidos: 99 }));
  await assertSucceeds(getDoc(doc(alumno(), 'aportes_pedidos_alumnos/p1_alumno')));
  await assertFails(getDoc(doc(otro(), 'aportes_pedidos_alumnos/p1_alumno')));
});

test('libro de reclamaciones: solo el admin lee; nadie escribe desde la app', async () => {
  await assertFails(getDoc(doc(anonimo(), 'reclamos/LR-2026-000001')));
  await assertFails(getDoc(doc(alumno(), 'reclamos/LR-2026-000001')));
  await assertFails(setDoc(doc(anonimo(), 'reclamos/LR-2026-000001'), { nombre: 'x' }));
  await assertFails(setDoc(doc(admin(), 'reclamos/LR-2026-000001'), { nombre: 'x' }));
  await assertSucceeds(getDoc(doc(admin(), 'reclamos/LR-2026-000001')));
  await assertFails(getDoc(doc(admin(), 'contadores/reclamos_2026')));
  await assertFails(getDoc(doc(anonimo(), 'limites_reclamos/abc')));
});
