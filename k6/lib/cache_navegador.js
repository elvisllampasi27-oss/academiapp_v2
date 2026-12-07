/**
 * La caché de un navegador, simplificada: lo justo para que un usuario
 * virtual de k6 no descargue de nuevo lo que un celular real ya tiene.
 *
 * - Fresco (dentro de `max-age`): no se pide nada.
 * - Vencido o `no-cache`: se revalida con `If-None-Match` (ETag) o
 *   `If-Modified-Since`; el servidor responde 304 sin cuerpo si no cambió.
 * - `no-store` o sin validadores: se vuelve a pedir entero.
 *
 * No usa nada de k6, así se prueba con Node (k6/test/).
 */

export function crearCache() {
  return new Map();
}

/** Lee una cabecera sin importar mayúsculas (k6 las normaliza a su modo). */
function cabecera(headers, nombre) {
  if (!headers) return undefined;
  const buscada = nombre.toLowerCase();
  for (const clave of Object.keys(headers)) {
    if (clave.toLowerCase() === buscada) return headers[clave];
  }
  return undefined;
}

/** 'public, max-age=60' → { public: true, 'max-age': 60 } */
export function leerCacheControl(valor) {
  const resultado = {};
  if (!valor) return resultado;
  for (const parte of String(valor).split(',')) {
    const [clave, dato] = parte.trim().toLowerCase().split('=');
    if (!clave) continue;
    if (dato === undefined) {
      resultado[clave] = true;
    } else {
      const numero = Number(dato.replace(/"/g, ''));
      resultado[clave] = Number.isFinite(numero) ? numero : dato;
    }
  }
  return resultado;
}

/**
 * Qué haría el navegador antes de pedir `url`:
 * { accion: 'usar' | 'revalidar' | 'pedir', headers }
 */
export function antesDePedir(cache, url, ahoraMs) {
  const guardado = cache.get(url);
  if (!guardado) return { accion: 'pedir', headers: {} };
  if (guardado.frescoHastaMs > ahoraMs) return { accion: 'usar', headers: {} };
  if (guardado.etag) {
    return { accion: 'revalidar', headers: { 'If-None-Match': guardado.etag } };
  }
  if (guardado.ultimaModificacion) {
    return {
      accion: 'revalidar',
      headers: { 'If-Modified-Since': guardado.ultimaModificacion },
    };
  }
  return { accion: 'pedir', headers: {} };
}

function frescoHasta(control, ahoraMs) {
  if (control['no-cache']) return 0;
  const maxAge = typeof control['max-age'] === 'number' ? control['max-age'] : 0;
  return ahoraMs + maxAge * 1000;
}

/** Guarda (o renueva) lo que respondió el servidor. */
export function despuesDeResponder(cache, url, status, headers, ahoraMs) {
  const control = leerCacheControl(cabecera(headers, 'Cache-Control'));

  if (status === 304) {
    const guardado = cache.get(url);
    if (guardado) guardado.frescoHastaMs = frescoHasta(control, ahoraMs);
    return;
  }
  if (status !== 200) return;
  if (control['no-store']) {
    cache.delete(url);
    return;
  }
  const etag = cabecera(headers, 'ETag');
  const ultimaModificacion = cabecera(headers, 'Last-Modified');
  if (!etag && !ultimaModificacion && !control['max-age']) {
    cache.delete(url);
    return;
  }
  cache.set(url, {
    etag,
    ultimaModificacion,
    frescoHastaMs: frescoHasta(control, ahoraMs),
  });
}
