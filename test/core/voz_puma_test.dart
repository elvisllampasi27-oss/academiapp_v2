import 'package:academiapp_v2/core/presentation/voz_puma.dart';
import 'package:academiapp_v2/features/assessment/presentation/widgets/mensaje_puma.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mensaje del resultado', () {
    test('todo bien: felicita con el tema', () {
      final m = mensajeDelPuma(correctas: 5, total: 5, tema: 'Polinomios');
      expect(m.texto, contains('Polinomios'));
    });

    test('casi todo: señala la que falló', () {
      final m = mensajeDelPuma(
        correctas: 4,
        total: 5,
        tema: 'Polinomios',
        primeraFallada: 3,
      );
      expect(m.texto, contains('la que fallaste'));
      expect(m.texto, contains('pregunta 3'));
    });

    test('la mitad: cuenta las falladas', () {
      final m = mensajeDelPuma(correctas: 2, total: 4, tema: 'x');
      expect(m.texto, contains('las 2 que fallaste'));
    });

    test('pocas: da ánimo, sin burlarse', () {
      final m = mensajeDelPuma(correctas: 0, total: 4, tema: 'x');
      expect(m.texto, startsWith('Tranquilo'));
    });
  });

  group('voz en español', () {
    test('prefiere el acento peruano o latino', () {
      expect(
        VozPumaDispositivo.elegirIdioma(['en-US', 'es-ES', 'es-US']),
        'es-US',
      );
      expect(VozPumaDispositivo.elegirIdioma(['es_PE', 'es-ES']), 'es_PE');
    });

    test('si no hay acento preferido, cualquier español', () {
      expect(VozPumaDispositivo.elegirIdioma(['en-GB', 'es-AR']), 'es-AR');
    });

    test('sin español no hay voz (queda solo el texto)', () {
      expect(VozPumaDispositivo.elegirIdioma(['en-US', 'pt-BR']), isNull);
    });
  });

  group('voz de hombre', () {
    test('elige la voz masculina aunque haya otras mejores en acento', () {
      final voz = VozPumaDispositivo.elegirVoz([
        {
          'name': 'Microsoft Camila Online (Natural) - Spanish (Peru)',
          'locale': 'es-PE',
        },
        {
          'name': 'Microsoft Alex Online (Natural) - Spanish (Peru)',
          'locale': 'es-PE',
        },
        {'name': 'Microsoft Raul - Spanish (Mexico)', 'locale': 'es-MX'},
      ]);
      expect(voz?.nombre, 'Microsoft Alex Online (Natural) - Spanish (Peru)');
      expect(voz?.esHombre, isTrue);
    });

    test('usa el género cuando el sistema lo dice (iOS)', () {
      final voz = VozPumaDispositivo.elegirVoz([
        {'name': 'Paulina', 'locale': 'es-MX', 'gender': 'female'},
        {'name': 'Desconocida', 'locale': 'es-ES', 'gender': 'male'},
      ]);
      expect(voz?.nombre, 'Desconocida');
    });

    test('"female" no se confunde con "male"', () {
      final voz = VozPumaDispositivo.elegirVoz([
        {'name': 'es-us-female-1', 'locale': 'es-US'},
      ]);
      expect(voz?.esHombre, isFalse);
    });

    test('sin voces en español no elige ninguna', () {
      expect(
        VozPumaDispositivo.elegirVoz([
          {'name': 'Microsoft David - English', 'locale': 'en-US'},
        ]),
        isNull,
      );
    });
  });
}
