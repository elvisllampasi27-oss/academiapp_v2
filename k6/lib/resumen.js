/**
 * Convierte el resumen que k6 entrega a handleSummary(data) en una tabla
 * Markdown para el informe (capítulo 13). Sin nada de k6: se prueba con Node.
 */

function metrica(datos, nombre) {
  return (datos.metrics && datos.metrics[nombre]) || null;
}

function valor(datos, nombre, campo) {
  const m = metrica(datos, nombre);
  return m && m.values && typeof m.values[campo] === 'number' ? m.values[campo] : null;
}

const ms = (n) => `${Math.round(n)} ms`;

function porcentaje(rate) {
  const p = rate * 100;
  return `${Number.isInteger(p) ? p : p.toFixed(p < 1 ? 2 : 1)} %`;
}

function bytes(n) {
  if (n >= 1e9) return `${+(n / 1e9).toFixed(2)} GB`;
  if (n >= 1e6) return `${+(n / 1e6).toFixed(1)} MB`;
  return `${Math.round(n / 1e3)} kB`;
}

function duracion(totalMs) {
  const s = Math.round(totalMs / 1000);
  const min = Math.floor(s / 60);
  return min > 0 ? `${min} min ${s % 60} s` : `${s} s`;
}

function tiempos(datos, nombre) {
  const p95 = valor(datos, nombre, 'p(95)');
  const promedio = valor(datos, nombre, 'avg');
  return p95 === null ? 'no medida' : `${ms(p95)} / ${ms(promedio)}`;
}

export function tablaResumen(datos, escenario, fecha) {
  const pedidos = valor(datos, 'http_reqs', 'count');
  const porSegundo = valor(datos, 'http_reqs', 'rate');
  const fallos = valor(datos, 'http_req_failed', 'rate');
  const r304 = valor(datos, 'cache_respuestas_304', 'rate');
  const recibidos = valor(datos, 'data_received', 'count');
  const checks = valor(datos, 'checks', 'rate');
  const duracionMs = datos.state && datos.state.testRunDurationMs;

  const filas = [
    ['Usuarios virtuales (máximo)', valor(datos, 'vus_max', 'max') ?? '—'],
    ['Visitas completas', valor(datos, 'iterations', 'count') ?? '—'],
    [
      'Pedidos HTTP',
      pedidos === null ? '—' : `${pedidos} (${+porSegundo.toFixed(1)} por segundo)`,
    ],
    ['Pedidos fallidos', fallos === null ? '—' : porcentaje(fallos)],
    ['Hosting: p95 / promedio', tiempos(datos, 'http_req_duration{tipo:hosting}')],
    [
      'Función estadoExamenSemanal: p95 / promedio',
      tiempos(datos, 'http_req_duration{tipo:funcion}'),
    ],
    [
      'Archivos que no se pidieron (caché fresca)',
      valor(datos, 'cache_pedidos_evitados', 'count') ?? 0,
    ],
    ['Revalidaciones que respondieron 304', r304 === null ? '—' : porcentaje(r304)],
    ['Datos recibidos', recibidos === null ? '—' : bytes(recibidos)],
    ['Comprobaciones correctas', checks === null ? '—' : porcentaje(checks)],
    ['Duración', duracionMs ? duracion(duracionMs) : '—'],
  ];

  const lineas = [
    `## Prueba de carga: ${escenario} (${fecha})`,
    '',
    '| Métrica | Valor |',
    '|---|---|',
    ...filas.map(([nombre, dato]) => `| ${nombre} | ${dato} |`),
    '',
    '### Umbrales',
    '',
    '| Umbral | Resultado |',
    '|---|---|',
  ];
  for (const [nombre, m] of Object.entries(datos.metrics || {})) {
    for (const [umbral, resultado] of Object.entries((m && m.thresholds) || {})) {
      const ok = resultado && resultado.ok;
      lineas.push(`| \`${nombre}\` \`${umbral}\` | ${ok ? '✅ cumple' : '❌ no cumple'} |`);
    }
  }
  return `${lineas.join('\n')}\n`;
}
