// Pruebas de punta a punta (spec 015): la app real, desde su raíz
// (AcademiApp), con todos los servicios falsos en memoria. Se toca la
// pantalla como lo haría un postulante.
//
// En el celular:  flutter test integration_test -d <id>
// En Chrome (CI): ver .github/workflows/e2e.yml

import 'package:academiapp_v2/app/app.dart';
import 'package:academiapp_v2/features/identity/presentation/pages/registro_page.dart';
import 'package:academiapp_v2/features/premium/presentation/premium_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'apoyo/acciones.dart';
import 'apoyo/sinchi_falso.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Abre Sinchi en [escenario], como si se abriera la app.
  Future<SinchiFalso> abrir(WidgetTester tester, Escenario escenario) async {
    if (!tester.testTextInput.isRegistered) tester.testTextInput.register();
    final sinchi = SinchiFalso(escenario);
    await tester.pumpWidget(AcademiApp(dependencias: sinchi.dependencias()));
    return sinchi;
  }

  /// Cierra la app al terminar cada flujo (las animaciones se detienen).
  Future<void> cerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  testWidgets('E2E-1 · se registra, se prepara su plan y llega al Inicio', (
    tester,
  ) async {
    final sinchi = await abrir(tester, Escenario.nuevo);

    // Bienvenida (después del puma de carga) → Crear cuenta.
    await esperar(tester, find.text('Tu ingreso a la UNSCH empieza aquí'));
    await capturar(binding, tester, 'e2e1_1_bienvenida');
    await tocar(tester, find.text('Crear cuenta'));

    // Formulario de registro.
    await esperar(tester, find.text('Crea tu cuenta'));
    final campos = find.descendant(
      of: find.byType(RegistroPage),
      matching: find.byType(TextField),
    );
    await escribir(tester, campos.at(0), 'Ana Quispe');
    await escribir(tester, campos.at(1), 'ana@sinchi.pe');
    await escribir(tester, campos.at(2), 'secreta123');
    await escribir(tester, campos.at(3), 'secreta123');

    // Carrera: hoja con buscador.
    await tocar(tester, find.text('Carrera a la que postulas'));
    await escribir(tester, find.widgetWithText(TextField, 'Buscar'), 'Derech');
    await tocar(tester, find.text('Derecho'));
    await capturar(binding, tester, 'e2e1_2_registro');
    await tocar(tester, find.text('Crear cuenta'));

    // El servidor prepara su matrícula con prueba gratis.
    await esperar(tester, find.text('¡Bienvenido a Sinchi, Ana!'));
    expect(sinchi.preparacion.llamadas, 1);
    expect(sinchi.usuarios.usuarios['uid-nuevo']?.carreraPostulada, 'Derecho');
    await capturar(binding, tester, 'e2e1_3_plan_preparado');
    await tocar(tester, find.text('Empezar'));

    // Su Inicio, con la ruta de hoy y la invitación a practicar.
    await esperar(tester, find.text('Tu ruta de hoy'));
    expect(find.textContaining('Resuelve las prácticas'), findsOneWidget);
    await capturar(binding, tester, 'e2e1_4_inicio');

    await cerrar(tester);
  });

  testWidgets('E2E-2 · entra a un tema, da el quiz y su ruta se actualiza', (
    tester,
  ) async {
    final sinchi = await abrir(tester, Escenario.conPlan);

    await esperar(tester, find.text('Tu ruta de hoy'));
    expect(find.textContaining('Resuelve las prácticas'), findsOneWidget);

    // Cursos → Álgebra → Polinomios.
    await irAPestana(tester, 'Cursos');
    await tocar(tester, find.text('Álgebra'));
    await tocar(tester, find.text('Polinomios'));

    // El tema: lo que aprenderá y su quiz (sin video cuenta como vista).
    await esperar(tester, find.text('Grado de un polinomio'));
    await esperar(tester, find.text('Quiz del tema'));
    await capturar(binding, tester, 'e2e2_1_tema');
    await tocar(tester, find.text('Empezar quiz'));

    // Responde una mal (a) y una bien (b) y envía.
    await esperar(tester, find.text('Pregunta 1 de 2'));
    await tocar(tester, find.text('Opción uno'));
    await tocar(tester, find.text('Siguiente'));
    await esperar(tester, find.text('Pregunta 2 de 2'));
    await tocar(tester, find.text('Opción dos'));
    await tocar(tester, find.text('Enviar'));

    // Corrige el servidor (falso): una sola llamada y 2 evidencias.
    await esperar(tester, find.text('1 de 2 correctas'));
    expect(sinchi.correccion.intentos, hasLength(1));
    expect(sinchi.correccion.ultimasRespuestas, {'p1': 'a', 'p2': 'b'});
    expect(sinchi.evidencias, hasLength(2));
    await capturar(binding, tester, 'e2e2_2_correccion');

    // De vuelta al Inicio: el BKT ya tiene datos y no pide practicar.
    await volverAlInicio(tester);
    await irAPestana(tester, 'Inicio');
    await esperarQueSeVaya(
      tester,
      find.textContaining('Resuelve las prácticas'),
    );
    expect(find.text('Para reforzar'), findsOneWidget);
    await capturar(binding, tester, 'e2e2_3_inicio_con_ruta');

    await cerrar(tester);
  });

  testWidgets('E2E-3 · da el examen semanal y ve su puesto en el ranking', (
    tester,
  ) async {
    final sinchi = await abrir(tester, Escenario.conPlan);

    await esperar(tester, find.text('Tu ruta de hoy'));
    await irAPestana(tester, 'Exámenes');

    // Un solo intento: pide confirmar.
    await esperar(tester, find.textContaining('un solo intento'));
    await capturar(binding, tester, 'e2e3_1_examenes');
    await tocar(tester, find.widgetWithText(FilledButton, 'Empezar'));
    await esperar(tester, find.text('¿Empezar el examen semanal?'));
    await tocar(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Empezar'),
      ),
    );

    // Responde las dos preguntas (la correcta es la b) y termina.
    await esperar(tester, find.text('Enunciado e1'));
    await tocar(tester, find.text('Opción dos'));
    await tocar(tester, find.text('Siguiente'));
    await esperar(tester, find.text('Enunciado e2'));
    await tocar(tester, find.text('Opción dos'));
    await capturar(binding, tester, 'e2e3_2_examen');
    await tocar(tester, find.widgetWithText(FilledButton, 'Terminar'));
    await esperar(tester, find.text('¿Terminar el examen?'));
    await tocar(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Terminar'),
      ),
    );

    // Su nota, y un solo envío al servidor.
    await esperar(tester, find.text('2 de 2 correctas'));
    expect(sinchi.examenes.envios, 1);
    await capturar(binding, tester, 'e2e3_3_resultado');

    // Su puesto en el ranking.
    await tocar(tester, find.text('Ver mi puesto en el ranking'));
    await esperar(tester, find.text('12 estudiantes lo dieron'));
    // Su propia fila va marcada como suya.
    expect(find.text('Ana Q. (tú)'), findsWidgets);
    await capturar(binding, tester, 'e2e3_4_ranking');

    await cerrar(tester);
  });

  testWidgets('E2E-4 · con la prueba vencida ve la pausa y va a Premium', (
    tester,
  ) async {
    await abrir(tester, Escenario.enPausa);

    await esperar(tester, find.textContaining('Tu plan está en pausa'));
    expect(find.text('Tu ruta de hoy'), findsNothing);
    await capturar(binding, tester, 'e2e4_1_pausa');

    await tocar(tester, find.text('Hazte Premium'));
    await esperar(tester, find.byType(PremiumPage));
    if (kIsWeb) {
      // En la web se paga con Culqi (Yape o tarjeta).
      await esperar(tester, find.text('Pagar con Yape o tarjeta'));
      expect(find.textContaining('S/ 29'), findsWidgets);
    }
    await capturar(binding, tester, 'e2e4_2_premium');

    await cerrar(tester);
  });
}
