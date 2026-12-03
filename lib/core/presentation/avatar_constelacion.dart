import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animaciones.dart';
import 'colores_app.dart';

/// Avatares del alumno: animales de Ayacucho dibujados como constelaciones,
/// con los puntos dorados de la esfera del tutor. Diseño propio.
enum AnimalAvatar {
  condor(
    'Cóndor',
    '6,28 16,22 26,27 32,31 38,27 48,22 58,28 32,19 32,45 27,51 37,51',
    '0-1 1-2 2-3 3-4 4-5 5-6 3-7 3-8 8-9 8-10',
    alas: {0, 1, 2, 4, 5, 6},
  ),
  colibri(
    'Colibrí',
    '6,18 20,25 26,26 35,33 45,45 39,48 31,29 40,13 47,17',
    '0-1 1-2 2-3 3-4 3-5 2-6 6-7 7-8 8-3',
    alas: {7, 8},
  ),
  llama(
    'Llama',
    '13,16 20,11 19,5 24,6 23,31 45,32 25,53 43,53 48,27',
    '0-1 1-2 1-3 1-4 4-5 4-6 5-7 5-8',
  ),
  zorro(
    'Zorro andino',
    '10,30 22,23 19,13 28,15 26,33 44,35 56,23 58,34 27,50 43,50',
    '0-1 1-2 2-3 3-1 1-4 4-5 5-6 6-7 7-5 4-8 5-9',
  ),
  vizcacha(
    'Vizcacha',
    '22,6 28,8 26,22 20,26 32,38 28,52 44,50 52,34 56,22',
    '0-2 1-2 2-3 2-4 4-5 4-6 6-7 7-8',
  );

  final String nombre;

  /// Puntos "x,y" en una cuadrícula de 64 × 64, separados por espacios.
  final String _puntos;

  /// Líneas "a-b" entre puntos (por su orden), separadas por espacios.
  final String _lineas;

  /// Puntos que se mueven como alas (suben y bajan).
  final Set<int> alas;

  const AnimalAvatar(
    this.nombre,
    this._puntos,
    this._lineas, {
    this.alas = const {},
  });

  List<Offset> get puntos => [
    for (final par in _puntos.split(' '))
      Offset(
        double.parse(par.split(',').first),
        double.parse(par.split(',').last),
      ),
  ];

  List<(int, int)> get lineas => [
    for (final par in _lineas.split(' '))
      (int.parse(par.split('-').first), int.parse(par.split('-').last)),
  ];

  /// El guardado en el perfil; si no hay (o no se reconoce), el cóndor.
  static AnimalAvatar desde(String? nombre) {
    for (final animal in values) {
      if (animal.name == nombre) return animal;
    }
    return condor;
  }
}

/// La constelación del [animal], viva: los puntos titilan, un brillo
/// recorre las líneas y las alas aletean despacio. Quieta con "reducir
/// animaciones" o con [animado] en false.
class AvatarConstelacion extends StatefulWidget {
  final AnimalAvatar animal;
  final double tamano;
  final bool animado;

  const AvatarConstelacion({
    super.key,
    required this.animal,
    this.tamano = 44,
    this.animado = true,
  });

  @override
  State<AvatarConstelacion> createState() => _AvatarConstelacionState();
}

class _AvatarConstelacionState extends State<AvatarConstelacion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustar();
  }

  @override
  void didUpdateWidget(AvatarConstelacion anterior) {
    super.didUpdateWidget(anterior);
    _ajustar();
  }

  void _ajustar() {
    final mover = widget.animado && !sinAnimaciones(context);
    if (mover && !_reloj.isAnimating) {
      _reloj.repeat();
    } else if (!mover) {
      _reloj
        ..stop()
        ..value = 0.25;
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.tamano),
        painter: _PintorConstelacion(animal: widget.animal, reloj: _reloj),
      ),
    );
  }
}

class _PintorConstelacion extends CustomPainter {
  final AnimalAvatar animal;
  final Animation<double> reloj;

  _PintorConstelacion({required this.animal, required this.reloj})
    : super(repaint: reloj);

  @override
  void paint(Canvas canvas, Size size) {
    final t = reloj.value;
    final escala = size.width / 64;
    final ola = 2 * math.pi;

    // Flota un poco (sube y baja).
    final flota = -1.2 * math.sin(t * ola);
    // Las alas se cierran y abren tres veces por ciclo.
    final aleteo = 1 - 0.4 * (0.5 + 0.5 * math.sin(t * ola * 3));

    final puntos = animal.puntos;
    final lineas = animal.lineas;

    Offset punto(int i) {
      final p = puntos[i];
      final y = animal.alas.contains(i) ? 30 + (p.dy - 30) * aleteo : p.dy;
      return Offset(p.dx * escala, (y + flota) * escala);
    }

    final linea = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.2, 1.6 * escala)
      ..color = ColoresApp.dorado.withValues(alpha: 0.55);
    for (final (a, b) in lineas) {
      canvas.drawLine(punto(a), punto(b), linea);
    }

    // Un brillo recorre las líneas una tras otra.
    final brillo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = linea.strokeWidth
      ..color = ColoresApp.doradoClaro;
    final n = lineas.length;
    final avance = t * n;
    for (final (i, (a, b)) in lineas.indexed) {
      final parte = (avance - i).clamp(0.0, 1.0);
      if (parte <= 0 || avance - i > 2) continue;
      final desde = punto(a);
      final hasta = Offset.lerp(desde, punto(b), parte)!;
      brillo.color = ColoresApp.doradoClaro.withValues(
        alpha: avance - i > 1 ? 2 - (avance - i) : 1,
      );
      canvas.drawLine(desde, hasta, brillo);
    }

    // Los puntos titilan, cada uno a su ritmo.
    final relleno = Paint();
    final radio = math.max(1.6, 2.6 * escala);
    for (var i = 0; i < puntos.length; i++) {
      final luz = 0.5 + 0.5 * math.sin((t * 2 + i * 0.13) * ola);
      relleno.color = ColoresApp.doradoClaro.withValues(
        alpha: 0.45 + 0.55 * luz,
      );
      canvas.drawCircle(punto(i), radio, relleno);
    }
  }

  @override
  bool shouldRepaint(_PintorConstelacion anterior) =>
      anterior.animal != animal || anterior.reloj != reloj;
}

/// El avatar dentro de un círculo con borde dorado fino o, si [conCirculo]
/// es false, solo (más grande, sin marco).
class AvatarEnCirculo extends StatelessWidget {
  final AnimalAvatar animal;

  /// Lado del círculo (y del avatar cuando va sin círculo).
  final double tamano;
  final bool conCirculo;

  const AvatarEnCirculo({
    super.key,
    required this.animal,
    required this.tamano,
    this.conCirculo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: conCirculo
          ? BoxDecoration(
              shape: BoxShape.circle,
              color: ColoresApp.doradoClaro.withValues(alpha: 0.08),
              border: Border.all(
                color: ColoresApp.doradoClaro.withValues(alpha: 0.5),
                width: 0.6,
              ),
            )
          : null,
      child: AvatarConstelacion(
        animal: animal,
        tamano: conCirculo ? tamano * 0.74 : tamano,
      ),
    );
  }
}
