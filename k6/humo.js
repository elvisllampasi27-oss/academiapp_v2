// K6-1 · Humo: 2 alumnos durante 1 minuto. Siempre primero: comprueba que
// el script, la cuenta de prueba y las direcciones funcionan.
import { alumnoAbreSinchi, preparar, resumir, umbrales } from './lib/flujo.js';

export const options = {
  scenarios: {
    humo: { executor: 'constant-vus', vus: 2, duration: '1m' },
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
  return resumir(data, 'humo');
}
