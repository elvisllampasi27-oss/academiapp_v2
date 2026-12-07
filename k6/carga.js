// K6-2 · Carga normal: sube a 50 alumnos en 1 min y se queda 5 min.
import { alumnoAbreSinchi, preparar, resumir, umbrales } from './lib/flujo.js';

export const options = {
  scenarios: {
    carga: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '1m', target: 50 },
        { duration: '5m', target: 50 },
        { duration: '30s', target: 0 },
      ],
      gracefulRampDown: '15s',
    },
  },
  thresholds: umbrales('estricto'),
  discardResponseBodies: true,
};

export function setup() {
  return preparar();
}

export default function (datos) {
  alumnoAbreSinchi(datos);
}

export function handleSummary(data) {
  return resumir(data, 'carga');
}
