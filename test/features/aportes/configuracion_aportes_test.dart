import 'package:academiapp_v2/features/aportes/domain/configuracion_aportes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin documento, Aportes queda apagado y solo para admin', () {
    final c = ConfiguracionAportes.desdeMapa(null);
    expect(c.activo, isFalse);
    expect(c.soloAdmin, isTrue);
    expect(c.porcentaje, 0);
    expect(c.maxSegVideo, 180);
    expect(c.topeGlobalSubidasDia, 15);
  });

  test('ignora valores con tipo equivocado y limita el porcentaje', () {
    final c = ConfiguracionAportes.desdeMapa({
      'activo': 'true',
      'porcentaje': 250,
      'maxSubidasDia': -1,
      'topeVistasDia': 12.7,
    });
    expect(c.activo, isFalse);
    expect(c.porcentaje, 100);
    expect(c.maxSubidasDia, 3);
    expect(c.topeVistasDia, 12);
  });

  test('ida y vuelta por el mapa', () {
    const c = ConfiguracionAportes(activo: true, porcentaje: 25);
    final vuelta = ConfiguracionAportes.desdeMapa(c.aMapa());
    expect(vuelta.aMapa(), c.aMapa());
  });

  test('cubeta estable: los mismos valores que las funciones', () {
    // Iguales a functions/test/aportes_configuracion.test.js.
    expect(cubetaAportes('alumno'), 89);
    expect(cubetaAportes('otro'), 41);
    expect(cubetaAportes('jefe'), 21);
    expect(cubetaAportes('kXq3Zp9LmN2wT7vR1sYb4cDe5fG6'), 87);
    expect(cubetaAportes(''), 61);
  });

  test('quién ve Aportes según los interruptores', () {
    const base = ConfiguracionAportes(
      activo: true,
      soloAdmin: false,
      porcentaje: 50,
    );
    expect(base.puedeVer(uid: 'otro', esAdmin: false), isTrue);
    expect(base.puedeVer(uid: 'alumno', esAdmin: false), isFalse);

    const soloAdmin = ConfiguracionAportes(activo: true, porcentaje: 100);
    expect(soloAdmin.puedeVer(uid: 'otro', esAdmin: false), isFalse);
    expect(soloAdmin.puedeVer(uid: 'jefe', esAdmin: true), isTrue);

    const apagado = ConfiguracionAportes(soloAdmin: false, porcentaje: 100);
    expect(apagado.puedeVer(uid: 'jefe', esAdmin: true), isFalse);
  });
}
