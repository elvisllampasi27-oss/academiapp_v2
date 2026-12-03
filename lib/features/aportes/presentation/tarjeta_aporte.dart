import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/presentation/animaciones.dart';
import '../../../core/presentation/colores_app.dart';
import '../domain/aporte.dart';

/// Sombra para que el texto se lea sobre cualquier video o foto.
const _sombra = [Shadow(blurRadius: 10, color: Color(0x99000000))];

/// Un aporte a pantalla completa en el scroll: el contenido, sus datos abajo
/// y los botones a la derecha. Dos toques seguidos dan «me gusta» con un
/// corazón grande, como en TikTok.
class TarjetaAporte extends StatefulWidget {
  final Aporte aporte;

  /// Es la página que se ve: solo esa avanza su video.
  final bool activa;
  final bool meGusta;
  final bool guardado;
  final VoidCallback alMeGusta;
  final VoidCallback alGuardar;
  final VoidCallback alDescargar;
  final VoidCallback alMas;

  const TarjetaAporte({
    super.key,
    required this.aporte,
    required this.activa,
    required this.meGusta,
    required this.guardado,
    required this.alMeGusta,
    required this.alGuardar,
    required this.alDescargar,
    required this.alMas,
  });

  @override
  State<TarjetaAporte> createState() => _TarjetaAporteState();
}

class _TarjetaAporteState extends State<TarjetaAporte> {
  var _corazones = 0;

  void _dobleToque() {
    if (!widget.meGusta) widget.alMeGusta();
    HapticFeedback.lightImpact();
    setState(() => _corazones++);
  }

  void _meGusta() {
    if (!widget.meGusta) HapticFeedback.lightImpact();
    widget.alMeGusta();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.aporte;
    final marcaDeAgua = a.tipo != TipoAporte.pdf;

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onDoubleTap: _dobleToque,
          child: switch (a.tipo) {
            TipoAporte.video => VideoDePrueba(aporte: a, activo: widget.activa),
            TipoAporte.pdf => PaginasDePrueba(aporte: a),
            TipoAporte.fotos => FotosDePrueba(aporte: a),
          },
        ),
        if (marcaDeAgua)
          Positioned(
            top: 96,
            right: 16,
            child: SafeArea(
              child: Text(
                'Sinchi · ${a.docenteNombre}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0x80FFFFFF),
                ),
              ),
            ),
          ),
        IgnorePointer(
          child: Center(child: CorazonGrande(disparo: _corazones)),
        ),
        Positioned(left: 16, right: 84, bottom: 112, child: _Datos(aporte: a)),
        Positioned(
          right: 8,
          bottom: 116,
          child: Column(
            children: [
              BotonRiel(
                icono: widget.meGusta ? Icons.favorite : Icons.favorite_border,
                etiqueta: 'Me gusta',
                texto: '${a.meGusta + (widget.meGusta ? 1 : 0)}',
                color: widget.meGusta ? ColoresApp.perfil : null,
                disparo: widget.meGusta,
                alTocar: _meGusta,
              ),
              BotonRiel(
                icono: widget.guardado ? Icons.bookmark : Icons.bookmark_border,
                etiqueta: 'Guardar',
                texto: widget.guardado ? 'Guardado' : 'Guardar',
                disparo: widget.guardado,
                alTocar: widget.alGuardar,
              ),
              BotonRiel(
                icono: Icons.download_rounded,
                etiqueta: 'Descargar',
                texto: 'Descargar',
                alTocar: widget.alDescargar,
              ),
              BotonRiel(
                icono: Icons.more_horiz,
                etiqueta: 'Más opciones',
                alTocar: widget.alMas,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Datos extends StatelessWidget {
  final Aporte aporte;

  const _Datos({required this.aporte});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x2EFFFFFF),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(aporte.detalle, style: const TextStyle(fontSize: 12)),
        ),
        const SizedBox(height: 8),
        Text(
          '${aporte.curso} · ${aporte.tema}',
          style: const TextStyle(
            fontSize: 13,
            color: ColoresApp.apagado,
            shadows: _sombra,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          aporte.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 19,
            height: 1.25,
            fontWeight: FontWeight.w800,
            shadows: _sombra,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          aporte.docenteNombre,
          style: const TextStyle(fontSize: 14, shadows: _sombra),
        ),
      ],
    );
  }
}

/// Botón redondo de la columna de la derecha. Rebota cuando [disparo]
/// cambia (al dar me gusta o guardar).
class BotonRiel extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final String? texto;
  final Color? color;
  final Object? disparo;
  final VoidCallback alTocar;

  const BotonRiel({
    super.key,
    required this.icono,
    required this.etiqueta,
    required this.alTocar,
    this.texto,
    this.color,
    this.disparo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Rebote(
            disparo: disparo,
            child: Material(
              color: const Color(0x66000000),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: etiqueta,
                onPressed: alTocar,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    icono,
                    key: ValueKey(icono),
                    color: color ?? ColoresApp.texto,
                  ),
                ),
              ),
            ),
          ),
          if (texto case final t?)
            Text(t, style: const TextStyle(fontSize: 12, shadows: _sombra)),
        ],
      ),
    );
  }
}

/// Crece un 30 % y vuelve cada vez que [disparo] cambia.
class Rebote extends StatefulWidget {
  final Object? disparo;
  final Widget child;

  const Rebote({super.key, required this.disparo, required this.child});

  @override
  State<Rebote> createState() => _ReboteState();
}

class _ReboteState extends State<Rebote> with SingleTickerProviderStateMixin {
  late final AnimationController _control = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );

  @override
  void didUpdateWidget(Rebote anterior) {
    super.didUpdateWidget(anterior);
    if (widget.disparo != anterior.disparo && !sinAnimaciones(context)) {
      _control.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _control,
      child: widget.child,
      builder: (context, hijo) {
        final escala = 1 + 0.3 * math.sin(_control.value * math.pi);
        return Transform.scale(scale: escala, child: hijo);
      },
    );
  }
}

/// El corazón grande del doble toque: crece pasándose un poco, se asienta y
/// se desvanece. Corre cada vez que [disparo] cambia.
class CorazonGrande extends StatefulWidget {
  final int disparo;

  const CorazonGrande({super.key, required this.disparo});

  @override
  State<CorazonGrande> createState() => _CorazonGrandeState();
}

class _CorazonGrandeState extends State<CorazonGrande>
    with SingleTickerProviderStateMixin {
  late final AnimationController _control = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void didUpdateWidget(CorazonGrande anterior) {
    super.didUpdateWidget(anterior);
    if (widget.disparo != anterior.disparo && !sinAnimaciones(context)) {
      _control.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  /// Escala y opacidad según el avance t (de 0 a 1).
  static (double, double) forma(double t) {
    if (t <= 0 || t >= 1) return (0, 0);
    final crece = Curves.easeOutBack.transform(math.min(t / 0.35, 1.0));
    final opacidad = t < 0.6 ? 1.0 : 1 - (t - 0.6) / 0.4;
    return (0.4 + 0.6 * crece, opacidad);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _control,
      builder: (context, _) {
        final (escala, opacidad) = forma(_control.value);
        return Opacity(
          opacity: opacidad,
          child: Transform.scale(
            scale: escala,
            child: const Icon(
              Icons.favorite,
              size: 110,
              color: ColoresApp.perfil,
              shadows: _sombra,
            ),
          ),
        );
      },
    );
  }
}

/// Mientras no hay reproductor (llega con Bunny): un fondo con el avance
/// del video, que se pausa con un toque.
class VideoDePrueba extends StatefulWidget {
  final Aporte aporte;
  final bool activo;

  const VideoDePrueba({super.key, required this.aporte, required this.activo});

  @override
  State<VideoDePrueba> createState() => _VideoDePruebaState();
}

class _VideoDePruebaState extends State<VideoDePrueba>
    with SingleTickerProviderStateMixin {
  late final AnimationController _avance = AnimationController(
    vsync: this,
    duration: Duration(seconds: math.max(widget.aporte.medida, 1)),
  );
  var _pausado = false;

  @override
  void initState() {
    super.initState();
    if (widget.activo) _avance.repeat();
  }

  @override
  void didUpdateWidget(VideoDePrueba anterior) {
    super.didUpdateWidget(anterior);
    if (widget.activo == anterior.activo) return;
    if (widget.activo && !_pausado) {
      _avance.repeat();
    } else {
      _avance.stop();
    }
  }

  void _alternar() {
    setState(() => _pausado = !_pausado);
    if (_pausado) {
      _avance.stop();
    } else if (widget.activo) {
      _avance.repeat();
    }
  }

  @override
  void dispose() {
    _avance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _alternar,
      child: ColoredBox(
        color: const Color(0xFF17181D),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Center(
              child: Text(
                'Vista de prueba: aquí va el video',
                style: TextStyle(color: ColoresApp.tenue),
              ),
            ),
            Center(
              child: AnimatedOpacity(
                opacity: _pausado ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 84,
                  color: Color(0xCCFFFFFF),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 100,
              child: AnimatedBuilder(
                animation: _avance,
                builder: (context, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: _avance.value,
                    minHeight: 3,
                    color: ColoresApp.texto,
                    backgroundColor: const Color(0x33FFFFFF),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un PDF: sus páginas se pasan de lado, con el número abajo.
class PaginasDePrueba extends StatefulWidget {
  final Aporte aporte;

  const PaginasDePrueba({super.key, required this.aporte});

  @override
  State<PaginasDePrueba> createState() => _PaginasDePruebaState();
}

class _PaginasDePruebaState extends State<PaginasDePrueba> {
  var _pagina = 0;

  @override
  Widget build(BuildContext context) {
    final total = math.max(widget.aporte.medida, 1);
    return ColoredBox(
      color: const Color(0xFF17181D),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 64, 0, 250),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  itemCount: total,
                  onPageChanged: (i) => setState(() => _pagina = i),
                  itemBuilder: (context, i) => _HojaPdf(
                    titulo: widget.aporte.titulo,
                    docente: widget.aporte.docenteNombre,
                    pagina: i + 1,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${_pagina + 1} / $total · desliza de lado',
                style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HojaPdf extends StatelessWidget {
  final String titulo;
  final String docente;
  final int pagina;

  const _HojaPdf({
    required this.titulo,
    required this.docente,
    required this.pagina,
  });

  @override
  Widget build(BuildContext context) {
    // Una hoja de tamaño fijo que se escala al espacio que haya: no se
    // desborda en pantallas bajas (ni en la ventana del navegador).
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: FittedBox(
          child: Container(
            width: 260,
            height: 360,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ColoresApp.texto,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Color(0xFF18181B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                for (final ancho in const [1.0, 1.0, 0.7, 0.0, 1.0, 0.85, 0.6])
                  _Linea(ancho: ancho),
                const Spacer(),
                Center(
                  child: Text(
                    'Sinchi · $docente · pág. $pagina',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF71717A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  final double ancho;

  const _Linea({required this.ancho});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: ancho,
        child: Container(
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFA1A1AA),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

/// Fotos: se pasan de lado, con puntos que marcan cuál se ve.
class FotosDePrueba extends StatefulWidget {
  final Aporte aporte;

  const FotosDePrueba({super.key, required this.aporte});

  @override
  State<FotosDePrueba> createState() => _FotosDePruebaState();
}

class _FotosDePruebaState extends State<FotosDePrueba> {
  var _foto = 0;

  @override
  Widget build(BuildContext context) {
    final total = math.max(widget.aporte.medida, 1);
    return ColoredBox(
      color: const Color(0xFF17181D),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            itemCount: total,
            onPageChanged: (i) => setState(() => _foto = i),
            itemBuilder: (context, i) => Container(
              margin: const EdgeInsets.fromLTRB(0, 120, 0, 280),
              color: const Color(0xFF2A2B31),
              alignment: Alignment.center,
              child: Text(
                'Foto ${i + 1} de $total',
                style: const TextStyle(color: ColoresApp.tenue),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 256,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < total; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _foto ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _foto
                          ? ColoresApp.texto
                          : const Color(0x59FFFFFF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
