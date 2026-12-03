import 'package:flutter/material.dart';

import '../core/presentation/colores_app.dart';
import '../core/presentation/animaciones.dart';
import '../core/presentation/panel_lateral.dart';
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

  /// El Perfil en un panel que entra desde la derecha (null: no hay panel).
  /// Se abre con `claveScaffold.currentState!.openEndDrawer()`.
  final Widget? panelPerfil;
  final GlobalKey<ScaffoldState>? claveScaffold;

  const EstudianteShell({
    super.key,
    required this.pestanas,
    required this.indice,
    this.fondo = const SizedBox.shrink(),
    this.panelPerfil,
    this.claveScaffold,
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
          key: widget.claveScaffold,
          extendBody: true,
          endDrawer: switch (widget.panelPerfil) {
            final panel? => PanelLateral(child: panel),
            null => null,
          },
          endDrawerEnableOpenDragGesture: false,
          drawerScrimColor: const Color(0x8C000000),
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
                  _Burbuja(centro: centro, color: color, quieto: quieto),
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

/// La burbuja de la pestaña elegida: un círculo que, al cambiar de pestaña,
/// se estira como una gota (el borde de adelante llega primero y el de atrás
/// lo alcanza) y vuelve a ser círculo. En el camino cambia de color.
class _Burbuja extends StatefulWidget {
  final double centro;
  final Color color;
  final bool quieto;

  const _Burbuja({
    required this.centro,
    required this.color,
    required this.quieto,
  });

  @override
  State<_Burbuja> createState() => _BurbujaState();
}

class _BurbujaState extends State<_Burbuja> {
  static const _lado = 50.0;
  static const _rapido = Duration(milliseconds: 320);
  static const _lento = Duration(milliseconds: 620);

  /// Hacia dónde fue el último cambio (true: a la derecha).
  bool _haciaLaDerecha = true;

  @override
  void didUpdateWidget(_Burbuja anterior) {
    super.didUpdateWidget(anterior);
    if (widget.centro != anterior.centro) {
      _haciaLaDerecha = widget.centro > anterior.centro;
    }
  }

  @override
  Widget build(BuildContext context) {
    final quieto = widget.quieto;
    final izquierda = widget.centro - _lado / 2;
    final derecha = widget.centro + _lado / 2;
    // El borde que va adelante se mueve rápido; el de atrás, lento.
    final tiempoIzquierda = _haciaLaDerecha ? _lento : _rapido;
    final tiempoDerecha = _haciaLaDerecha ? _rapido : _lento;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: izquierda),
      duration: quieto ? Duration.zero : tiempoIzquierda,
      curve: Curves.easeInOutCubic,
      builder: (context, x1, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: derecha),
        duration: quieto ? Duration.zero : tiempoDerecha,
        curve: Curves.easeInOutCubic,
        builder: (context, x2, _) => Positioned(
          left: x1,
          width: x2 - x1,
          top: (64 - _lado) / 2,
          height: _lado,
          child: AnimatedContainer(
            duration: quieto ? Duration.zero : _lento,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(_lado / 2),
            ),
          ),
        ),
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
