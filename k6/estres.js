// K6-3 · Estrés: escalones de 50 hasta 200 alumnos para ver dónde empieza a
// degradarse. Umbrales amplios: cruzarlos es un hallazgo, no un error.
import { alumnoAbreSinchi, preparar, resumir, umbrales } from './lib/flujo.js';

export const options = {
  scenarios: {
    estres: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '1m', target: 50 },
        { duration: '1m', target: 50 },
        { duration: '1m', target: 100 },
        { duration: '1m', target: 100 },
        { duration: '1m', target: 150 },
        { duration: '1m', target: 150 },
        { duration: '1m', target: 200 },
        { duration: '1m', target: 200 },
        { duration: '30s', target: 0 },
      ],
      gracefulRampDown: '15s',
    },
  },
  thresholds: umbrales('amplio'),
  discardResponseBodies: true,
};

export function setup() {
  return preparar();
}

export default function (datos) {
  alumnoAbreSinchi(datos);
}

export function handleSummary(data) {
  return resumir(data, 'estres');
}
