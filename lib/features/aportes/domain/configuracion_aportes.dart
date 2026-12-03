import 'dart:convert';

/// Interruptores y límites de Aportes (documento `config/funciones`). Los
/// edita el administrador en el panel; la app y las funciones los leen.
///
/// Los valores por defecto son los de un sistema apagado: si el documento no
/// existe o trae basura, nadie sube ni ve nada (fallar cerrado). Deben ser
/// los mismos de `functions/src/aportes/configuracion.js`.
class ConfiguracionAportes {
  /// Interruptor general: apagado, todo Aportes se esconde.
  final bool activo;

  /// Solo los administradores suben y ven (fase de prueba).
  final bool soloAdmin;

  /// Porcentaje de alumnos (0 a 100) que ven el scroll.
  final int porcentaje;

  final int topeVistasDia;
  final int topeGlobalSubidasDia;
  final int maxSubidasDia;
  final int maxPendientes;
  final int esperaSegundos;
  final int maxSegVideo;
  final int maxBytesVideo;
  final int maxBytesPdf;
  final int maxFotos;
  final int maxBytesFoto;
  final int reputacionVentana;
  final int reputacionUmbral;
  final int terminosVersion;

  const ConfiguracionAportes({
    this.activo = false,
    this.soloAdmin = true,
    this.porcentaje = 0,
    this.topeVistasDia = 40,
    this.topeGlobalSubidasDia = 15,
    this.maxSubidasDia = 3,
    this.maxPendientes = 5,
    this.esperaSegundos = 60,
    this.maxSegVideo = 180,
    this.maxBytesVideo = 300 * 1000 * 1000,
    this.maxBytesPdf = 5 * 1000 * 1000,
    this.maxFotos = 10,
    this.maxBytesFoto = 1000 * 1000,
    this.reputacionVentana = 10,
    this.reputacionUmbral = 7,
    this.terminosVersion = 1,
  });

  factory ConfiguracionAportes.desdeMapa(Map<String, dynamic>? m) {
    const d = ConfiguracionAportes();
    if (m == null) return d;
    bool logico(String k, bool defecto) =>
        m[k] is bool ? m[k] as bool : defecto;
    int entero(String k, int defecto) {
      final v = m[k];
      if (v is! num || !v.isFinite || v < 0) return defecto;
      return v.floor();
    }

    final porcentaje = entero('porcentaje', d.porcentaje);
    return ConfiguracionAportes(
      activo: logico('activo', d.activo),
      soloAdmin: logico('soloAdmin', d.soloAdmin),
      porcentaje: porcentaje > 100 ? 100 : porcentaje,
      topeVistasDia: entero('topeVistasDia', d.topeVistasDia),
      topeGlobalSubidasDia: entero(
        'topeGlobalSubidasDia',
        d.topeGlobalSubidasDia,
      ),
      maxSubidasDia: entero('maxSubidasDia', d.maxSubidasDia),
      maxPendientes: entero('maxPendientes', d.maxPendientes),
      esperaSegundos: entero('esperaSegundos', d.esperaSegundos),
      maxSegVideo: entero('maxSegVideo', d.maxSegVideo),
      maxBytesVideo: entero('maxBytesVideo', d.maxBytesVideo),
      maxBytesPdf: entero('maxBytesPdf', d.maxBytesPdf),
      maxFotos: entero('maxFotos', d.maxFotos),
      maxBytesFoto: entero('maxBytesFoto', d.maxBytesFoto),
      reputacionVentana: entero('reputacionVentana', d.reputacionVentana),
      reputacionUmbral: entero('reputacionUmbral', d.reputacionUmbral),
      terminosVersion: entero('terminosVersion', d.terminosVersion),
    );
  }

  Map<String, Object> aMapa() => {
    'activo': activo,
    'soloAdmin': soloAdmin,
    'porcentaje': porcentaje,
    'topeVistasDia': topeVistasDia,
    'topeGlobalSubidasDia': topeGlobalSubidasDia,
    'maxSubidasDia': maxSubidasDia,
    'maxPendientes': maxPendientes,
    'esperaSegundos': esperaSegundos,
    'maxSegVideo': maxSegVideo,
    'maxBytesVideo': maxBytesVideo,
    'maxBytesPdf': maxBytesPdf,
    'maxFotos': maxFotos,
    'maxBytesFoto': maxBytesFoto,
    'reputacionVentana': reputacionVentana,
    'reputacionUmbral': reputacionUmbral,
    'terminosVersion': terminosVersion,
  };

  /// ¿Este usuario ve Aportes (el scroll)?
  bool puedeVer({required String uid, required bool esAdmin}) {
    if (!activo) return false;
    if (esAdmin) return true;
    if (soloAdmin) return false;
    return cubetaAportes(uid) < porcentaje;
  }
}

/// Cubeta estable de 0 a 99 para un uid (FNV-1a de 32 bits sobre UTF-8).
/// El mismo uid cae siempre en la misma cubeta, aquí y en las funciones.
/// Se multiplica por partes (16777619 = 2^24 + 403) para no pasar de 2^53:
/// así da lo mismo en Android y en la web.
int cubetaAportes(String uid) {
  var h = 0x811c9dc5;
  for (final byte in utf8.encode(uid)) {
    h = (h ^ byte) % 4294967296;
    h = (h * 403 + (h % 256) * 16777216) % 4294967296;
  }
  return h % 100;
}
