import { test } from 'node:test';
import assert from 'node:assert/strict';

import { tablaResumen } from '../lib/resumen.js';

// Forma del objeto que k6 entrega a handleSummary(data).
const datos = {
  state: { testRunDurationMs: 390_000 },
  metrics: {
    vus_max: { values: { max: 50 } },
    iterations: { values: { count: 1200 } },
    http_reqs: { values: { count: 4800, rate: 12.3 } },
    http_req_failed: {
      values: { rate: 0.0025 },
      thresholds: { 'rate<0.01': { ok: true } },
    },
    'http_req_duration{tipo:hosting}': {
      values: { avg: 95.4, 'p(95)': 210.2, max: 900 },
      thresholds: { 'p(95)<800': { ok: true } },
    },
    'http_req_duration{tipo:funcion}': {
      values: { avg: 320.6, 'p(95)': 1650.9, max: 4000 },
      thresholds: { 'p(95)<1500': { ok: false } },
    },
    cache_pedidos_evitados: { values: { count: 3000 } },
    cache_respuestas_304: { values: { rate: 0.874 } },
    data_received: { values: { count: 1_250_000_000 } },
    checks: { values: { rate: 0.999 } },
  },
};

test('arma la tabla del informe con lo importante', () => {
  const md = tablaResumen(datos, 'carga', '2026-12-07 10:00');
  assert.match(md, /## Prueba de carga: carga \(2026-12-07 10:00\)/);
  assert.match(md, /\| Usuarios virtuales \(máximo\) \| 50 \|/);
  assert.match(md, /\| Visitas completas \| 1200 \|/);
  assert.match(md, /\| Pedidos HTTP \| 4800 \(12\.3 por segundo\) \|/);
  assert.match(md, /\| Pedidos fallidos \| 0\.25 % \|/);
  assert.match(md, /\| Hosting: p95 \/ promedio \| 210 ms \/ 95 ms \|/);
  assert.match(md, /\| Función estadoExamenSemanal: p95 \/ promedio \| 1651 ms \/ 321 ms \|/);
  assert.match(md, /\| Archivos que no se pidieron \(caché fresca\) \| 3000 \|/);
  assert.match(md, /\| Revalidaciones que respondieron 304 \| 87\.4 % \|/);
  assert.match(md, /\| Datos recibidos \| 1\.25 GB \|/);
  assert.match(md, /\| Duración \| 6 min 30 s \|/);
});

test('cada umbral con su resultado', () => {
  const md = tablaResumen(datos, 'carga', 'hoy');
  assert.match(md, /\| `http_req_failed` `rate<0\.01` \| ✅ cumple \|/);
  assert.match(md, /\| `http_req_duration\{tipo:funcion\}` `p\(95\)<1500` \| ❌ no cumple \|/);
});

test('sin cuenta de prueba (solo Hosting) no inventa datos de la función', () => {
  const soloHosting = structuredClone(datos);
  delete soloHosting.metrics['http_req_duration{tipo:funcion}'];
  delete soloHosting.metrics.cache_respuestas_304;
  const md = tablaResumen(soloHosting, 'humo', 'hoy');
  assert.match(md, /\| Función estadoExamenSemanal: p95 \/ promedio \| no medida \|/);
  assert.match(md, /\| Revalidaciones que respondieron 304 \| — \|/);
});
