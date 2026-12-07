// K6-4 · Pico del sábado: 10 alumnos y de golpe 150 en 30 s (se abre el
// examen semanal), 1 min así y bajan.
import { alumnoAbreSinchi, preparar, resumir, umbrales } from './lib/flujo.js';

export const options = {
  scenarios: {
    pico: {
      executor: 'ramping-vus',
      startVUs: 10,
      stages: [
        { duration: '30s', target: 10 },
        { duration: '30s', target: 150 },
        { duration: '1m', target: 150 },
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
  return resumir(data, 'pico');
}
