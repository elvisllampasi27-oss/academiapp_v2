import 'dart:convert';
import 'dart:math';

import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/domain/configuracion_aportes.dart';
import 'package:academiapp_v2/features/aportes/domain/subida_aporte.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

ArchivoElegido archivo(
  String nombre, {
  int bytes = 1000,
  List<int> contenido = const [1, 2, 3],
}) {
  return ArchivoElegido(
    nombre: nombre,
    ruta: '/tmp/$nombre',
    bytes: bytes,
    tipoContenido: tipoContenidoDe(nombre),
    leer: () => Stream.value(contenido),
  );
}

const _video = TipoAporte.video;
const _pdf = TipoAporte.pdf;
const _fotos = TipoAporte.fotos;

void main() {
  const config = ConfiguracionAportes();

  test('tipo de archivo por la extensión', () {
    expect(tipoContenidoDe('VID_2026.MP4'), 'video/mp4');
    expect(tipoContenidoDe('clase.mov'), 'video/quicktime');
    expect(tipoContenidoDe('resumen.pdf'), 'application/pdf');
    expect(tipoContenidoDe('pizarra.jpeg'), 'image/jpeg');
    expect(tipoContenidoDe('sin_extension'), 'application/octet-stream');
  });

  test('revisa el archivo antes de subir', () {
    String? problema(TipoAporte t, List<ArchivoElegido> a, {int? seg}) {
      return problemaDeArchivos(
        tipo: t,
        archivos: a,
        config: config,
        duracionSeg: seg,
      );
    }

    final mp4 = archivo('a.mp4');
    final once = [for (var i = 0; i < 11; i++) archivo('$i.jpg')];
    expect(problema(_video, []), 'Elige un archivo.');
    expect(problema(_video, [mp4], seg: 150), isNull);
    expect(problema(_video, [mp4], seg: 200), contains('3:20'));
    expect(problema(_video, [archivo('a.pdf')]), 'Eso no es un video.');
    expect(
      problema(_video, [archivo('a.mp4', bytes: 300000001)]),
      contains('300 MB'),
    );
    expect(problema(_pdf, [archivo('a.pdf')]), isNull);
    expect(problema(_pdf, [archivo('a.jpg')]), 'Eso no es un PDF.');
    expect(problema(_fotos, [archivo('a.jpg'), archivo('b.png')]), isNull);
    expect(problema(_fotos, once), 'Son hasta 10 fotos.');
    expect(
      problema(_fotos, [archivo('a.jpg', bytes: 1000001)]),
      contains('1 MB'),
    );
  });

  test('el id nuevo es un UUID v4 (el formato que exige el servidor)', () {
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    for (var i = 0; i < 50; i++) {
      expect(nuevoAporteId(Random(i)), matches(uuid));
    }
    expect(nuevoAporteId(), isNot(nuevoAporteId()));
  });

  test('huella: SHA-256 del archivo (y de varios, juntas)', () async {
    final uno = archivo('a.pdf', contenido: utf8.encode('hola'));
    final esperada = sha256.convert(utf8.encode('hola')).toString();
    expect(await huellaDe([uno]), esperada);

    final otro = archivo('b.jpg', contenido: utf8.encode('chau'));
    final dos = await huellaDe([uno, otro]);
    expect(dos, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(dos, isNot(await huellaDe([otro, uno])));
  });

  test('lo que se manda al servidor', () {
    const pedido = PedidoSubida(
      aporteId: 'id',
      tipo: TipoAporte.video,
      titulo: 'Regla de tres',
      curso: 'Razonamiento Matemático',
      tema: 'Regla de tres',
      bytes: 10,
      duracionSeg: 90,
      hash: 'h',
      terminosVersion: 1,
    );
    final mapa = pedido.aMapa();
    expect(mapa['tipo'], 'video');
    expect(mapa['duracionSeg'], 90);
    expect(mapa.containsKey('fotos'), isFalse);
  });

  test('mis aportes: estado y motivo desde Firestore', () {
    final a = MiAporte.desdeMapa('x', {
      'tipo': 'pdf',
      'titulo': 'Fórmulas',
      'curso': 'Otros',
      'tema': 'Repaso general',
      'estado': 'rechazada',
      'motivoTexto': 'Tiene un error en la página 2',
    });
    expect(a.tipo, TipoAporte.pdf);
    expect(a.estado, EstadoAporte.rechazada);
    expect(a.motivo, 'Tiene un error en la página 2');
    expect(EstadoAporte.desde('cualquier cosa'), EstadoAporte.descartada);
  });
}
