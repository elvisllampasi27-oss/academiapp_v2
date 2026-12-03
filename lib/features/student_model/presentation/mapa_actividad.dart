import 'package:flutter/material.dart';

import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/formato_fecha.dart';
import '../domain/entities/actividad_alumno.dart';

/// "Tu actividad", como los cuadritos de GitHub: cada cuadrito es un día
/// (columnas por semana, filas de lunes a domingo) y cuanto más blanco, más
/// preguntas respondió ese día. Cada día nuevo suma su cuadrito: los días
/// que todavía no llegan no se dibujan.
class MapaActividad extends StatelessWidget {
  final ActividadAlumno actividad;

  const MapaActividad({super.key, required this.actividad});

  static const _lado = 11.0;
  static const _separacion = 3.0;
  static const _paso = _lado + _separacion;
  static const _altoMeses = 16.0;
  static const _anchoDias = 28.0;
  static const _nombresDias = ['Lun', '', 'Mié', '', 'Vie', '', ''];

  @override
  Widget build(BuildContext context) {
    final a = actividad;
    const alto = _altoMeses + 7 * _paso;
    const estiloFecha = TextStyle(fontSize: 12.5, color: ColoresApp.apagado);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: ColoresApp.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ColoresApp.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tu actividad',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Inicio · ${fechaLarga(a.inicio)}', style: estiloFecha),
              Text('Fin · ${fechaLarga(a.fin)}', style: estiloFecha),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: alto,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Días de la semana (fijos al deslizar), como en GitHub.
                Padding(
                  padding: const EdgeInsets.only(top: _altoMeses),
                  child: Column(
                    children: [
                      for (final dia in _nombresDias)
                        SizedBox(
                          height: _paso,
                          width: _anchoDias,
                          child: Text(
                            dia,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: ColoresApp.tenue,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _Semanas(actividad: a, alto: alto),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Las semanas, deslizables de lado. Se abre mostrando la última (hoy).
class _Semanas extends StatefulWidget {
  final ActividadAlumno actividad;
  final double alto;

  const _Semanas({required this.actividad, required this.alto});

  @override
  State<_Semanas> createState() => _SemanasState();
}

class _SemanasState extends State<_Semanas> {
  final _desplazamiento = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_desplazamiento.hasClients) return;
      _desplazamiento.jumpTo(_desplazamiento.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cuadritos = _Cuadritos(widget.actividad);
    return SingleChildScrollView(
      controller: _desplazamiento,
      scrollDirection: Axis.horizontal,
      child: CustomPaint(
        size: Size(cuadritos.semanas * MapaActividad._paso, widget.alto),
        painter: cuadritos,
      ),
    );
  }
}

class _Cuadritos extends CustomPainter {
  final ActividadAlumno a;

  _Cuadritos(this.a);

  static const _meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'set',
    'oct',
    'nov',
    'dic',
  ];

  /// Lugar del primer día en su semana (0 = lunes).
  int get _corrido => a.inicio.weekday - 1;

  /// Días con cuadrito: de su inicio a hoy (sin pasar del fin).
  int get _dibujados => (a.indiceHoy + 1).clamp(0, a.dias);

  int get semanas => _dibujados == 0 ? 0 : (_corrido + _dibujados - 1) ~/ 7 + 1;

  /// Nivel del día según cuántas preguntas respondió (0 a 4).
  static int nivelDelDia(int preguntas) => switch (preguntas) {
    0 => 0,
    <= 5 => 1,
    <= 15 => 2,
    <= 30 => 3,
    _ => 4,
  };

  static Color colorDe(int nivel) => switch (nivel) {
    1 => Colors.white.withValues(alpha: 0.28),
    2 => Colors.white.withValues(alpha: 0.5),
    3 => Colors.white.withValues(alpha: 0.75),
    4 => Colors.white,
    _ => const Color(0x17FFFFFF),
  };

  @override
  void paint(Canvas canvas, Size size) {
    const paso = MapaActividad._paso;
    const lado = MapaActividad._lado;
    const arriba = MapaActividad._altoMeses;
    const radio = Radius.circular(3);
    final relleno = Paint();
    var mesAnterior = -1;

    for (var d = 0; d < _dibujados; d++) {
      final lugar = _corrido + d;
      final semana = lugar ~/ 7;
      final x = semana * paso;
      final dia = a.diaEn(d);

      // Nombre del mes arriba, en la primera semana en que aparece.
      if (dia.month != mesAnterior && (dia.day <= 7 || d == 0)) {
        mesAnterior = dia.month;
        _texto(canvas, _meses[dia.month - 1], Offset(x, 0));
      }

      relleno.color = colorDe(nivelDelDia(a.totalDelDia(d)));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, arriba + (lugar % 7) * paso, lado, lado),
          radio,
        ),
        relleno,
      );
    }
  }

  void _texto(Canvas canvas, String texto, Offset donde) {
    final pintor = TextPainter(
      text: TextSpan(
        text: texto,
        style: const TextStyle(fontSize: 9.5, color: ColoresApp.tenue),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    pintor.paint(canvas, donde);
    pintor.dispose();
  }

  @override
  bool shouldRepaint(_Cuadritos anterior) => anterior.a != a;
}
