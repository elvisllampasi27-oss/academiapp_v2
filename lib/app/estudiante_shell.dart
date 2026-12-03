import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/presentation/colores_app.dart';
import '../core/presentation/animaciones.dart';
import '../core/presentation/vidrio_liquido.dart';

class PestanaApp {
  final String etiqueta;
  final IconData icono;
  final Widget contenido;

  /// Su color (chakra): el de la burbuja cuando está elegida.
  final Color color;

  const PestanaApp({
    required this.etiqueta,
    required this.icono,
    required this.contenido,
    this.color = ColoresApp.texto,
  });
}

/// Estructura de la app ya dentro: 5 pestañas con barra flotante.
/// Cada pestaña se construye recién la primera vez que se abre
/// (menos lecturas a Firestore al entrar) y luego conserva su estado.
class EstudianteShell extends StatefulWidget {
  final List<PestanaApp> pestanas;
  final ValueNotifier<int> indice;

  /// Lo que va detrás de todas las pestañas (la red de puntos).
  final Widget fondo;

  const EstudianteShell({
    super.key,
    required this.pestanas,
    required this.indice,
    this.fondo = const SizedBox.shrink(),
  });

  @override
  State<EstudianteShell> createState() => _EstudianteShellState();
}

class _EstudianteShellState extends State<EstudianteShell> {
  final Set<int> _visitadas = {};

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: widget.indice,
      builder: (context, actual, _) {
        _visitadas.add(actual);

        return Scaffold(
          extendBody: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              widget.fondo,
              // Al cambiar de pestaña la página reaparece con un desenfoque
              // corto. No se vuelve a crear: conserva su estado y no relee
              // nada. Las pestañas ocultas no animan (no gastan batería).
              ReaparicionDifuminada(
                disparo: actual,
                child: IndexedStack(
                  index: actual,
                  children: [
                    for (final (i, pestana) in widget.pestanas.indexed)
                      TickerMode(
                        enabled: i == actual,
                        child: _visitadas.contains(i)
                            ? pestana.contenido
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: BarraNavegacionApp(
            pestanas: widget.pestanas,
            actual: actual,
            alSeleccionar: (i) => widget.indice.value = i,
          ),
        );
      },
    );
  }
}

/// Barra flotante de vidrio líquido. La pestaña elegida lleva una burbuja
/// de su color que, al cambiar, viaja estirándose como una gota (una bola
/// grande y otra que la sigue más lento; un filtro las funde) y en el
/// camino transmuta al color de la pestaña nueva.
class BarraNavegacionApp extends StatelessWidget {
  final List<PestanaApp> pestanas;
  final int actual;
  final ValueChanged<int> alSeleccionar;

  const BarraNavegacionApp({
    super.key,
    required this.pestanas,
    required this.actual,
    required this.alSeleccionar,
  });

  /// Difumina las bolas y corta su borde: donde se tocan, se funden.
  static final _gota = ImageFilter.compose(
    outer: const ColorFilter.matrix(<double>[
      1, 0, 0, 0, 0, //
      0, 1, 0, 0, 0, //
      0, 0, 1, 0, 0, //
      0, 0, 0, 20, -2040, //
    ]),
    inner: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
  );

  static const _viaje = Duration(milliseconds: 450);
  static const _arrastre = Duration(milliseconds: 800);

  @override
  Widget build(BuildContext context) {
    final quieto = sinAnimaciones(context);
    final color = pestanas[actual].color;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: VidrioLiquido(
        radio: BorderRadius.circular(32),
        child: SizedBox(
          height: 64,
          child: LayoutBuilder(
            builder: (context, medidas) {
              final ancho = medidas.maxWidth / pestanas.length;
              final centro = ancho * (actual + 0.5);
              return Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ImageFiltered(
                        imageFilter: _gota,
                        child: Stack(
                          children: [
                            _Bola(
                              centro: centro,
                              lado: 50,
                              color: color,
                              duracion: quieto ? Duration.zero : _viaje,
                            ),
                            _Bola(
                              centro: centro,
                              lado: 36,
                              color: color,
                              duracion: quieto ? Duration.zero : _arrastre,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, pestana) in pestanas.indexed)
                        Expanded(
                          child: _ItemBarra(
                            pestana: pestana,
                            activo: i == actual,
                            alPresionar: () => alSeleccionar(i),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Una bola de la burbuja, centrada en [centro] (horizontal). Cambia de
/// color a la vez que viaja.
class _Bola extends StatelessWidget {
  final double centro;
  final double lado;
  final Color color;
  final Duration duracion;

  const _Bola({
    required this.centro,
    required this.lado,
    required this.color,
    required this.duracion,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: duracion,
      curve: Curves.easeInOutCubic,
      left: centro - lado / 2,
      top: (64 - lado) / 2,
      width: lado,
      height: lado,
      child: AnimatedContainer(
        duration: duracion,
        curve: Curves.easeInOutCubic,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _ItemBarra extends StatelessWidget {
  final PestanaApp pestana;
  final bool activo;
  final VoidCallback alPresionar;

  const _ItemBarra({
    required this.pestana,
    required this.activo,
    required this.alPresionar,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: activo,
      label: pestana.etiqueta,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alPresionar,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 64,
          child: Icon(
            pestana.icono,
            size: 22,
            color: activo ? ColoresApp.fondo : Colors.white60,
          ),
        ),
      ),
    );
  }
}

/// Pestaña que todavía no tiene contenido.
class PantallaProximamente extends StatelessWidget {
  final String titulo;
  final String mensaje;

  const PantallaProximamente({
    super.key,
    required this.titulo,
    required this.mensaje,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(mensaje, style: const TextStyle(color: ColoresApp.apagado)),
          ],
        ),
      ),
    );
  }
}
