import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/infrastructure/aportes_de_prueba.dart';
import 'package:academiapp_v2/features/aportes/infrastructure/repositorio_aportes_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ejemplos = RepositorioAportesDePrueba.ejemplos;

  test('la etiqueta dice el tipo y su medida', () {
    expect(ejemplos[0].detalle, 'Video · 2:35');
    expect(ejemplos[1].detalle, 'PDF · 3 páginas');
    expect(ejemplos[2].detalle, 'Fotos · 5');
    expect(duracionTexto(65), '1:05');
    expect(duracionTexto(180), '3:00');
  });

  test('el filtro acepta por tipo, curso y tema', () {
    const pdf = FiltroAportes(tipo: TipoAporte.pdf);
    expect(ejemplos.where(pdf.acepta).map((a) => a.id), ['demo-2', 'demo-6']);

    const tema = FiltroAportes(curso: 'Otros', tema: 'Ejercicios');
    expect(ejemplos.where(tema.acepta).map((a) => a.id), ['demo-3']);
    expect(tema.etiqueta, 'Ejercicios');
    expect(tema.tieneTema, isTrue);

    expect(FiltroAportes.todo.etiqueta, 'Todo');
    expect(FiltroAportes.todo.tieneTema, isFalse);
    expect(ejemplos.where(FiltroAportes.todo.acepta).length, ejemplos.length);
  });

  test('un aporte del servidor y las rutas de sus archivos', () {
    final video = aporteDesdeMapa('a1', {
      'tipo': 'video',
      'titulo': 'Regla de tres',
      'docenteUid': 'ana',
      'docenteNombre': 'Prof. Ana Q.',
      'curso': 'Aritmética',
      'tema': 'Regla de tres',
      'duracionSeg': 155,
      'meGusta': 3,
    });
    expect(video.detalle, 'Video · 2:35');
    expect(video.meGusta, 3);
    expect(rutasDeAporte(video), ['aportes/ana/a1/video']);

    final pdf = aporteDesdeMapa('a2', {'tipo': 'pdf', 'docenteUid': 'ana'});
    expect(pdf.detalle, 'PDF');
    expect(rutasDeAporte(pdf), ['aportes/ana/a2/documento']);

    final fotos = aporteDesdeMapa('a3', {
      'tipo': 'fotos',
      'docenteUid': 'ana',
      'fotos': 2,
    });
    expect(fotos.detalle, 'Fotos · 2');
    expect(rutasDeAporte(fotos), [
      'aportes/ana/a3/foto-1',
      'aportes/ana/a3/foto-2',
    ]);
  });

  test('el día del tope diario', () {
    expect(diaDeHoy(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });

  test('el filtro sabe si hay algo elegido', () {
    expect(FiltroAportes.todo.activo, isFalse);
    expect(const FiltroAportes(tipo: TipoAporte.video).activo, isTrue);
    expect(const FiltroAportes(curso: cursoOtros).activo, isTrue);
    expect(const FiltroAportes(curso: cursoOtros).tieneTema, isFalse);
  });
}
