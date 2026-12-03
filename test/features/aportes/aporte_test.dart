import 'package:academiapp_v2/features/aportes/domain/aporte.dart';
import 'package:academiapp_v2/features/aportes/infrastructure/aportes_de_prueba.dart';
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

  test('cursos y temas con aportes, sin repetir', () {
    expect(cursosCon(ejemplos), [
      'Razonamiento Matemático',
      'Otros',
      'Biología',
      'Física',
      'Química',
    ]);
    expect(temasDe(ejemplos, 'Razonamiento Matemático'), {
      'Regla de tres': 1,
      'Porcentajes': 1,
    });
  });
}
