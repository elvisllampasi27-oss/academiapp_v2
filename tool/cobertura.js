'use strict';

/**
 * Resume `coverage/lcov.info` (de `flutter test --coverage`) por capa y por
 * módulo, en una tabla Markdown. El CI la escribe en el resumen del job
 * (GITHUB_STEP_SUMMARY) y sube el lcov como artefacto (informe, cap. 5).
 *
 * Uso:
 *   node tool/cobertura.js coverage/lcov.info            # imprime la tabla
 *   node tool/cobertura.js coverage/lcov.info --minimo 70  # falla si baja de 70 %
 */

const fs = require('node:fs');

/** Lee el lcov: [{archivo, lineas, cubiertas}]. */
function leerLcov(texto) {
  const archivos = [];
  for (const bloque of texto.split('end_of_record')) {
    const sf = /^SF:(.+)$/m.exec(bloque);
    if (!sf) continue;
    const lf = /^LF:(\d+)$/m.exec(bloque);
    const lh = /^LH:(\d+)$/m.exec(bloque);
    archivos.push({
      archivo: sf[1].trim().replace(/\\/g, '/'),
      lineas: lf ? Number(lf[1]) : 0,
      cubiertas: lh ? Number(lh[1]) : 0,
    });
  }
  return archivos;
}

/** Capa de la arquitectura (cap. 3) a la que pertenece un archivo. */
function capa(archivo) {
  if (archivo.includes('/domain/')) return 'Dominio';
  if (archivo.includes('/infrastructure/')) return 'Infraestructura';
  if (archivo.startsWith('lib/admin/')) return 'Panel de control';
  if (archivo.includes('/presentation/') || archivo.startsWith('lib/app/')) {
    return 'Presentación';
  }
  return 'Núcleo y otros';
}

/** Módulo: la carpeta de `lib/features/`, o la primera carpeta de `lib/`. */
function modulo(archivo) {
  const m = /^lib\/features\/([^/]+)\//.exec(archivo);
  if (m) return m[1];
  const partes = archivo.split('/');
  return partes.length > 2 ? partes[1] : partes[partes.length - 1];
}

function agrupar(archivos, clave) {
  const grupos = new Map();
  for (const a of archivos) {
    const k = clave(a.archivo);
    const g = grupos.get(k) ?? { lineas: 0, cubiertas: 0 };
    g.lineas += a.lineas;
    g.cubiertas += a.cubiertas;
    grupos.set(k, g);
  }
  return [...grupos.entries()]
    .map(([nombre, g]) => ({ nombre, ...g }))
    .sort((x, y) => y.lineas - x.lineas);
}

function porcentaje(cubiertas, lineas) {
  return lineas === 0 ? 0 : (100 * cubiertas) / lineas;
}

function resumir(texto) {
  const archivos = leerLcov(texto);
  const lineas = archivos.reduce((s, a) => s + a.lineas, 0);
  const cubiertas = archivos.reduce((s, a) => s + a.cubiertas, 0);
  return {
    archivos: archivos.length,
    lineas,
    cubiertas,
    porcentaje: porcentaje(cubiertas, lineas),
    capas: agrupar(archivos, capa),
    modulos: agrupar(archivos, modulo),
  };
}

function tabla(titulo, filas) {
  const f = (n) => n.toLocaleString('es-PE');
  return [
    `| ${titulo} | Líneas | Cubiertas | % |`,
    '|---|---:|---:|---:|',
    ...filas.map(
      (g) =>
        `| ${g.nombre} | ${f(g.lineas)} | ${f(g.cubiertas)} | ${porcentaje(
          g.cubiertas,
          g.lineas,
        ).toFixed(1)} % |`,
    ),
  ].join('\n');
}

function markdown(r) {
  return [
    `### Cobertura de la app: ${r.porcentaje.toFixed(1)} %`,
    '',
    `${r.archivos} archivos de \`lib/\`, ${r.cubiertas} de ${r.lineas} líneas ejecutadas por las pruebas.`,
    '',
    tabla('Capa', r.capas),
    '',
    tabla('Módulo', r.modulos),
    '',
  ].join('\n');
}

if (require.main === module) {
  const [ruta, bandera, valor] = process.argv.slice(2);
  if (!ruta) {
    console.error('Uso: node tool/cobertura.js coverage/lcov.info [--minimo N]');
    process.exit(2);
  }
  const r = resumir(fs.readFileSync(ruta, 'utf8'));
  const md = markdown(r);
  console.log(md);
  if (process.env.GITHUB_STEP_SUMMARY) {
    fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, md);
  }
  if (bandera === '--minimo' && r.porcentaje < Number(valor)) {
    console.error(`Cobertura ${r.porcentaje.toFixed(1)} % < mínimo ${valor} %`);
    process.exit(1);
  }
}

module.exports = { leerLcov, capa, modulo, resumir, markdown };
