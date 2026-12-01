import 'package:academiapp_v2/core/enlaces.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saca el enlace del texto que copia TikTok al compartir', () {
    const copiado = 'Mira el LIVE de @ana https://vm.tiktok.com/ZMab/';
    expect(enlaceHttps(copiado), 'https://vm.tiktok.com/ZMab/');

    const perfil = 'https://www.tiktok.com/@ana?_t=ZM-8x&_r=1';
    expect(enlaceHttps(perfil), perfil);

    const conSalto = 'Mi canal:\nhttps://youtu.be/x';
    expect(enlaceHttps(conSalto), 'https://youtu.be/x');
  });

  test('completa el https y cambia http por https', () {
    expect(enlaceHttps('tiktok.com/@ana'), 'https://tiktok.com/@ana');
    expect(enlaceHttps('www.tiktok.com/@a'), 'https://www.tiktok.com/@a');
    expect(enlaceHttps('http://youtu.be/x'), 'https://youtu.be/x');
    expect(enlaceHttps('HTTPS://youtu.be/x'), 'https://youtu.be/x');
  });

  test('quita los signos pegados al final', () {
    const frase = '¡Sígueme! (https://www.tiktok.com/@ana).';
    expect(enlaceHttps(frase), 'https://www.tiktok.com/@ana');
  });

  test('sin enlace no devuelve nada', () {
    const textos = ['', '   ', '@ana', 'mi tiktok es ana', 'https://'];
    for (final texto in textos) {
      expect(enlaceHttps(texto), isNull, reason: texto);
    }
  });
}
