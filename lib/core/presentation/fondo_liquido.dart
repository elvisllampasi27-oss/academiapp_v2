import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'animaciones.dart';

/// Líquido de fondo (metabolas blancas): bolas que orbitan despacio y se
/// funden. Donde está el dedo aparece otra bola que se pega a las demás.
/// Se dibuja con un shader (tarjeta gráfica); si el celular no lo puede
/// cargar, no se dibuja nada. Con "reducir animaciones" se queda quieto.
class FondoLiquido extends StatefulWidget {
  /// Dónde está el dedo (null: no está tocando).
  final ValueNotifier<Offset?>? toque;

  /// Radio base de las bolas.
  final double radio;
  final double opacidad;

  const FondoLiquido({
    super.key,
    this.toque,
    this.radio = 34,
    this.opacidad = 0.32,
  });

  @override
  State<FondoLiquido> createState() => _FondoLiquidoState();
}

class _FondoLiquidoState extends State<FondoLiquido>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _carga;

  ui.FragmentProgram? _programa;
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 10),
  );

  /// Radio actual de la bola del dedo: crece al tocar y se encoge al soltar.
  double _radioDedo = 0;
  Offset _dedo = Offset.zero;

  @override
  void initState() {
    super.initState();
    _cargar();
    _reloj.addListener(_seguirDedo);
  }

  static Future<ui.FragmentProgram> _cargarPrograma() =>
      ui.FragmentProgram.fromAsset('shaders/liquido.frag');

  Future<void> _cargar() async {
    try {
      final programa = await (_carga ??= _cargarPrograma());
      if (mounted) setState(() => _programa = programa);
    } catch (_) {
      // Sin shader no hay líquido; el resto de la app sigue igual.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (sinAnimaciones(context)) {
      _reloj.stop();
    } else if (!_reloj.isAnimating) {
      _reloj.repeat();
    }
  }

  void _seguirDedo() {
    final toque = widget.toque?.value;
    if (toque != null) {
      // Al empezar a tocar, la bola nace donde está el dedo.
      _dedo = _radioDedo < 1 ? toque : Offset.lerp(_dedo, toque, 0.35)!;
    }
    final meta = toque == null ? 0.0 : widget.radio * 1.4;
    _radioDedo += (meta - _radioDedo) * 0.15;
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final programa = _programa;
    if (programa == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PintorLiquido(
            shader: programa.fragmentShader(),
            reloj: _reloj,
            estado: this,
          ),
        ),
      ),
    );
  }
}

class _PintorLiquido extends CustomPainter {
  final ui.FragmentShader shader;
  final AnimationController reloj;
  final _FondoLiquidoState estado;

  _PintorLiquido({
    required this.shader,
    required this.reloj,
    required this.estado,
  }) : super(repaint: reloj);

  @override
  void paint(Canvas canvas, Size size) {
    final segundos = (reloj.lastElapsedDuration?.inMilliseconds ?? 0) / 1000;
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, segundos)
      ..setFloat(3, estado._dedo.dx)
      ..setFloat(4, estado._dedo.dy)
      ..setFloat(5, estado._radioDedo < 1 ? 0 : estado._radioDedo)
      ..setFloat(6, estado.widget.radio)
      ..setFloat(7, estado.widget.opacidad);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PintorLiquido anterior) => true;
}
