import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/vidrio_liquido.dart';
import '../domain/aporte.dart';

/// Abre el filtro como una gota que nace del botón (su rectángulo en
/// pantalla, [origen]) y, al cerrarse, vuelve a encogerse en él.
Future<FiltroAportes?> abrirFiltro(
  BuildContext context, {
  required Rect origen,
  required List<Aporte> aportes,
  required List<CursoDelFiltro> cursos,
  required FiltroAportes actual,
}) {
  return Navigator.of(context).push(
    _RutaGota(
      origen: origen,
      hijo: VentanaFiltro(aportes: aportes, cursos: cursos, actual: actual),
    ),
  );
}

class _RutaGota extends PopupRoute<FiltroAportes> {
  final Rect origen;
  final Widget hijo;

  _RutaGota({required this.origen, required this.hijo});

  @override
  Color? get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Cerrar el filtro';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _Gota(animacion: animation, origen: origen, child: hijo);
  }
}

/// La ventana crece desde el botón pasándose un poco (como una gota que
/// se estira) y se asienta; al cerrar se encoge de vuelta, acelerando al
/// final. El contenido aparece cuando ya hay espacio.
class _Gota extends StatelessWidget {
  final Animation<double> animacion;
  final Rect origen;
  final Widget child;

  const _Gota({
    required this.animacion,
    required this.origen,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final pantalla = MediaQuery.sizeOf(context);
    final abajo = MediaQuery.paddingOf(context).bottom + 24;
    final ancho = math.min(pantalla.width - origen.left * 2, 380.0);
    final alto = math.min(
      pantalla.height * 0.72,
      pantalla.height - origen.top - abajo,
    );
    final destino = Rect.fromLTWH(origen.left, origen.top, ancho, alto);
    final quieto = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return AnimatedBuilder(
      animation: animacion,
      builder: (context, _) {
        final v = quieto ? 1.0 : animacion.value;
        final cerrando = animacion.status == AnimationStatus.reverse;
        final curva = cerrando ? Curves.easeOutCubic : Curves.easeOutBack;
        final t = curva.transform(v);
        final rect = Rect.lerp(origen, destino, t)!;
        final firme = math.min(math.max(t, 0.0), 1.0);
        final radio = lerpDouble(origen.height / 2, 24, firme)!;
        final aparece = const Interval(0.45, 1).transform(v);

        return Stack(
          children: [
            Positioned.fromRect(
              rect: rect,
              child: VidrioLiquido(
                radio: BorderRadius.circular(radio),
                child: Material(
                  color: const Color(0xCC0A0A0A),
                  child: Opacity(
                    opacity: aparece,
                    // Se arma con su tamaño final y se recorta: mientras
                    // crece no se aprieta ni se desborda.
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: ancho,
                      maxWidth: ancho,
                      minHeight: alto,
                      maxHeight: alto,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Lo que hay dentro: el tipo arriba; debajo, Curso y Tema, cada uno un
/// botón que se despliega en una lista y se recoge al elegir; abajo,
/// Filtrar.
class VentanaFiltro extends StatefulWidget {
  final List<Aporte> aportes;
  final List<CursoDelFiltro> cursos;
  final FiltroAportes actual;

  const VentanaFiltro({
    super.key,
    required this.aportes,
    required this.cursos,
    required this.actual,
  });

  @override
  State<VentanaFiltro> createState() => _VentanaFiltroState();
}

enum _Lista { curso, tema }

class _VentanaFiltroState extends State<VentanaFiltro> {
  late TipoAporte? _tipo = widget.actual.tipo;
  late String? _curso = widget.actual.curso;
  late String? _tema = widget.actual.tema;

  /// La lista desplegada (solo una a la vez).
  _Lista? _abierta;

  void _alternar(_Lista lista) {
    setState(() => _abierta = _abierta == lista ? null : lista);
  }

  void _elegirCurso(String? curso) {
    setState(() {
      if (curso != _curso) _tema = null;
      _curso = curso;
      _abierta = null;
    });
  }

  void _elegirTema(String? tema) {
    setState(() {
      _tema = tema;
      _abierta = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtro = FiltroAportes(tipo: _tipo, curso: _curso, tema: _tema);
    final curso = widget.cursos.where((c) => c.nombre == _curso).firstOrNull;
    final temas = curso?.temas ?? const <String>[];
    // Los temas que ya tienen algo se ven más claros.
    final delCurso = widget.aportes.where((a) => a.curso == _curso);
    final conAportes = delCurso.map((a) => a.tema).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Chip(
                    texto: 'Todo',
                    elegido: _tipo == null,
                    alTocar: () => setState(() => _tipo = null),
                  ),
                  for (final tipo in TipoAporte.values)
                    _Chip(
                      texto: tipo.etiqueta,
                      elegido: _tipo == tipo,
                      alTocar: () => setState(() => _tipo = tipo),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _Desplegable(
                titulo: 'Curso',
                valor: _curso ?? 'Todos',
                abierto: _abierta == _Lista.curso,
                alTocar: () => _alternar(_Lista.curso),
                opciones: [
                  _Opcion(
                    texto: 'Todos',
                    elegido: _curso == null,
                    alTocar: () => _elegirCurso(null),
                  ),
                  for (final c in widget.cursos)
                    _Opcion(
                      texto: c.nombre,
                      elegido: _curso == c.nombre,
                      alTocar: () => _elegirCurso(c.nombre),
                    ),
                  _Opcion(
                    texto: cursoOtros,
                    elegido: _curso == cursoOtros,
                    alTocar: () => _elegirCurso(cursoOtros),
                  ),
                ],
              ),
              _Desplegable(
                titulo: 'Tema',
                valor: _tema ?? 'Todos',
                abierto: _abierta == _Lista.tema,
                // Sin curso (u «Otros») no hay temas que elegir.
                alTocar: temas.isEmpty ? null : () => _alternar(_Lista.tema),
                opciones: [
                  _Opcion(
                    texto: 'Todos',
                    elegido: _tema == null,
                    alTocar: () => _elegirTema(null),
                  ),
                  for (final tema in temas)
                    _Opcion(
                      texto: tema,
                      elegido: _tema == tema,
                      tenue: !conAportes.contains(tema),
                      alTocar: () => _elegirTema(tema),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(filtro),
            child: const Text('Filtrar'),
          ),
        ),
      ],
    );
  }
}

/// Botón que muestra lo elegido y, al tocarlo, despliega su lista debajo
/// (y la recoge). Sin [alTocar] queda apagado.
class _Desplegable extends StatelessWidget {
  final String titulo;
  final String valor;
  final bool abierto;
  final VoidCallback? alTocar;
  final List<Widget> opciones;

  const _Desplegable({
    required this.titulo,
    required this.valor,
    required this.abierto,
    required this.alTocar,
    required this.opciones,
  });

  @override
  Widget build(BuildContext context) {
    final apagado = alTocar == null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      // Un Material (no una caja pintada) para que se vea el toque.
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ColoresApp.borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              enabled: !apagado,
              onTap: alTocar,
              title: Text(
                titulo,
                style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
              ),
              subtitle: Text(
                valor,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: apagado ? ColoresApp.tenue : ColoresApp.texto,
                ),
              ),
              trailing: AnimatedRotation(
                turns: abierto ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.expand_more),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: abierto
                  ? Column(children: opciones)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una fila de la lista desplegada; la elegida lleva un check.
class _Opcion extends StatelessWidget {
  final String texto;
  final bool elegido;
  final bool tenue;
  final VoidCallback alTocar;

  const _Opcion({
    required this.texto,
    required this.elegido,
    required this.alTocar,
    this.tenue = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      onTap: alTocar,
      title: Text(
        texto,
        style: TextStyle(
          fontSize: 15,
          fontWeight: elegido ? FontWeight.w700 : FontWeight.w400,
          color: tenue && !elegido ? ColoresApp.tenue : ColoresApp.texto,
        ),
      ),
      trailing: elegido ? const Icon(Icons.check, size: 20) : null,
    );
  }
}

/// Píldora del tipo: se llena de blanco al elegirla.
class _Chip extends StatelessWidget {
  final String texto;
  final bool elegido;
  final VoidCallback alTocar;

  const _Chip({
    required this.texto,
    required this.elegido,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: elegido,
      child: GestureDetector(
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: elegido ? ColoresApp.texto : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: elegido ? ColoresApp.texto : ColoresApp.bordeFuerte,
            ),
          ),
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 14,
              fontWeight: elegido ? FontWeight.w700 : FontWeight.w400,
              color: elegido ? ColoresApp.fondo : ColoresApp.texto,
            ),
          ),
        ),
      ),
    );
  }
}
