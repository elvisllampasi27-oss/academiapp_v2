import 'package:academiapp_v2/features/student_model/domain/entities/actividad_alumno.dart';
import 'package:academiapp_v2/features/student_model/presentation/mapa_actividad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra inicio y fin, sin leyenda ni resumen', (tester) async {
    final actividad = ActividadAlumno.desde(
      fechas: [DateTime(2026, 2, 20, 10), DateTime(2026, 2, 21, 19)],
      inicio: DateTime(2026, 2, 19),
      hoy: DateTime(2026, 3, 2),
      fin: DateTime(2026, 4, 20),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MapaActividad(actividad: actividad)),
      ),
    );

    expect(find.text('Inicio · 19 de febrero'), findsOneWidget);
    expect(find.text('Fin · 20 de abril'), findsOneWidget);
    expect(find.text('Menos'), findsNothing);
    expect(find.textContaining('días activos'), findsNothing);
  });
}
