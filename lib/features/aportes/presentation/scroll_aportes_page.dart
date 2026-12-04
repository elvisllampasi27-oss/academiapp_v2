import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/vidrio_liquido.dart';
import '../domain/aporte.dart';
import '../domain/repositorio_aportes.dart';
import 'tarjeta_aporte.dart';
import 'ventana_filtro.dart';

/// El scroll de Aportes: video, PDF y fotos, uno por pantalla, de arriba
/// abajo. Arriba, el filtro; al final (o si un tema está vacío), pedir el
/// tema. Con [soloGuardados], lo que el alumno guardó (sin filtro ni tope).
class ScrollAportesPage extends StatefulWidget {
  final RepositorioAportes repositorio;

  /// Los cursos del temario del alumno, con sus temas, para el filtro.
  final List<CursoDelFiltro> cursos;
  final bool soloGuardados;

  /// Reportar un aporte (null: solo se dan las gracias).
  final ValueChanged<Aporte>? alReportar;

  const ScrollAportesPage({
    super.key,
    required this.repositorio,
    this.cursos = const [],
    this.soloGuardados = false,
    this.alReportar,
  });

  @override
  State<ScrollAportesPage> createState() => _ScrollAportesPageState();
}

class _ScrollAportesPageState extends State<ScrollAportesPage> {
  late Future<List<Aporte>> _aportes = _primeraCarga();
  final _paginas = PageController();
  var _filtro = FiltroAportes.todo;
  var _actual = 0;

  /// Lo último sin curso elegido: de ahí salen los temas de «Otros».
  var _paraFiltro = const <Aporte>[];

  final _archivos = <String, Future<List<String>>>{};
  final _meGusta = <String>{};
  final _guardados = <String>{};
  final _cuentas = <String, int>{};
  final _sinInteres = <String>{};
  final _pedidos = <String>{};

  /// Tope diario: los que vio hoy antes de abrir y los de ahora.
  var _vistasPrevias = 0;
  var _tope = 40;
  final _vistos = <String>{};

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  Future<List<Aporte>> _primeraCarga() async {
    final sesion = widget.repositorio.sesion();
    final lista = await _cargar();
    final s = await sesion;
    _meGusta.addAll(s.meGusta);
    _guardados.addAll(s.guardados);
    _sinInteres.addAll(s.sinInteres);
    _vistasPrevias = s.vistasHoy;
    _tope = s.topeDiario;
    return lista;
  }

  Future<List<Aporte>> _cargar() async {
    final r = widget.repositorio;
    if (widget.soloGuardados) return r.guardados();
    final curso = _filtro.curso;
    final lista = await r.publicados(curso: curso, tema: _filtro.tema);
    if (curso == null) _paraFiltro = lista;
    return lista;
  }

  bool get _agotado =>
      !widget.soloGuardados && _vistasPrevias + _vistos.length >= _tope;

  /// Cuenta el aporte para el tope del día (una vez por aporte).
  void _ver(Aporte a) {
    if (widget.soloGuardados || _vistos.contains(a.id) || _agotado) return;
    _vistos.add(a.id);
    _anotarVistas();
  }

  Future<void> _anotarVistas() async {
    try {
      await widget.repositorio.anotarVistas(_vistasPrevias + _vistos.length);
    } catch (_) {
      // Sin conexión: en esta sesión el tope se cuenta igual.
    }
  }

  void _aviso(String texto, {SnackBarAction? accion}) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto), action: accion));
  }

  int _cuenta(Aporte a) => _cuentas[a.id] ?? a.meGusta;

  /// Se marca al instante; si el servidor no responde, se deshace.
  Future<void> _marcar(Aporte a, MarcaAporte marca) async {
    final conjunto = marca == MarcaAporte.meGusta ? _meGusta : _guardados;
    final valor = !conjunto.contains(a.id);
    final antes = _cuenta(a);
    void poner(bool v) {
      if (v) {
        conjunto.add(a.id);
      } else {
        conjunto.remove(a.id);
      }
    }

    setState(() {
      poner(valor);
      if (marca == MarcaAporte.meGusta) {
        _cuentas[a.id] = math.max(0, antes + (valor ? 1 : -1));
      }
    });
    if (marca == MarcaAporte.guardado && valor) {
      _aviso('Guardado. Lo encuentras en tu perfil.');
    }
    try {
      final cuenta = await widget.repositorio.marcar(a.id, marca, valor);
      if (mounted && marca == MarcaAporte.meGusta) {
        setState(() => _cuentas[a.id] = cuenta);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        poner(!valor);
        _cuentas[a.id] = antes;
      });
      _aviso('No se pudo guardar. Revisa tu conexión.');
    }
  }

  /// PDF y fotos: se baja la copia con marca de agua (un PDF).
  Future<void> _descargar(Aporte a) async {
    try {
      final enlace = await widget.repositorio.descarga(a);
      if (!mounted) return;
      if (enlace == null) {
        _aviso('La descarga se está preparando. Intenta en un rato.');
        return;
      }
      final abierto = await launchUrl(
        Uri.parse(enlace),
        mode: LaunchMode.externalApplication,
      );
      if (!abierto && mounted) _aviso('No se pudo abrir la descarga.');
    } catch (_) {
      if (mounted) _aviso('No se pudo descargar. Revisa tu conexión.');
    }
  }

  void _noMeInteresa(Aporte a, bool valor) {
    setState(() {
      if (valor) {
        _sinInteres.add(a.docenteUid);
      } else {
        _sinInteres.remove(a.docenteUid);
      }
    });
    widget.repositorio.noMeInteresa(a.docenteUid, valor).ignore();
  }

  Future<void> _abrirFiltro(Rect origen) async {
    final elegido = await abrirFiltro(
      context,
      origen: origen,
      aportes: _paraFiltro,
      cursos: widget.cursos,
      actual: _filtro,
    );
    if (elegido == null || !mounted) return;
    setState(() {
      _filtro = elegido;
      _actual = 0;
      _aportes = _cargar();
    });
    if (_paginas.hasClients) _paginas.jumpToPage(0);
  }

  /// El filtro nace del botón: se mide dónde está en la pantalla.
  final _claveBoton = GlobalKey();

  void _abrirDesdeBoton() {
    final caja = _claveBoton.currentContext?.findRenderObject();
    if (caja is! RenderBox) return;
    _abrirFiltro(caja.localToGlobal(Offset.zero) & caja.size);
  }

  String get _clavePedido => '${_filtro.curso}/${_filtro.tema}';

  Future<void> _pedir() async {
    final (curso, tema) = (_filtro.curso, _filtro.tema);
    if (curso == null || tema == null) return;
    final clave = _clavePedido;
    setState(() => _pedidos.add(clave));
    try {
      await widget.repositorio.pedirTema(curso, tema);
      if (mounted) _aviso('Listo. Anotamos tu pedido para los docentes.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _pedidos.remove(clave));
      _aviso('No se pudo enviar. Revisa tu conexión.');
    }
  }

  Future<void> _abrirMas(Aporte a) async {
    final opcion = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => VidrioLiquido(
        radio: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Material(
          color: const Color(0xB80A0A0A),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.block),
                  title: const Text('No me interesa este docente'),
                  subtitle: const Text('Ya no verás sus aportes'),
                  onTap: () => Navigator.of(context).pop('sinInteres'),
                ),
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Reportar este aporte'),
                  subtitle: const Text('Tiene un error o no es apropiado'),
                  onTap: () => Navigator.of(context).pop('reportar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (opcion) {
      case 'sinInteres':
        _noMeInteresa(a, true);
        _aviso(
          'No verás más aportes de ${a.docenteNombre}.',
          accion: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => _noMeInteresa(a, false),
          ),
        );
      case 'reportar':
        if (widget.alReportar case final reportar?) {
          reportar(a);
        } else {
          _aviso('Gracias. El equipo de Sinchi lo va a revisar.');
        }
    }
  }

  Widget _tarjeta(Aporte a, int i) {
    if (!_vistos.contains(a.id) && _agotado) {
      return PorHoy(tope: _tope);
    }
    if (i == _actual && !_vistos.contains(a.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ver(a));
    }
    return TarjetaAporte(
      key: ValueKey(a.id),
      aporte: a,
      activa: i == _actual,
      meGusta: _meGusta.contains(a.id),
      guardado: _guardados.contains(a.id),
      cuentaMeGusta: _cuenta(a),
      archivos: _archivos[a.id] ??= widget.repositorio.archivos(a),
      alMeGusta: () => _marcar(a, MarcaAporte.meGusta),
      alGuardar: () => _marcar(a, MarcaAporte.guardado),
      alDescargar: () => _descargar(a),
      alMas: () => _abrirMas(a),
    );
  }

  Widget _fin({required bool vacio}) {
    if (widget.soloGuardados) return FinGuardados(vacio: vacio);
    return FinDelScroll(
      vacio: vacio,
      puedePedir: _filtro.tieneTema,
      pedido: _pedidos.contains(_clavePedido),
      alPedir: _pedir,
      alOtroTema: _abrirDesdeBoton,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Aporte>>(
      future: _aportes,
      builder: (context, foto) {
        if (foto.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (foto.hasError) {
          return _Centro(
            texto: 'No se pudieron cargar los aportes.',
            alReintentar: () => setState(() => _aportes = _primeraCarga()),
          );
        }
        bool visible(Aporte a) =>
            !_sinInteres.contains(a.docenteUid) && _filtro.acepta(a);
        final lista = foto.data!.where(visible).toList();

        return Stack(
          fit: StackFit.expand,
          children: [
            if (lista.isEmpty)
              _fin(vacio: true)
            else
              PageView.builder(
                controller: _paginas,
                scrollDirection: Axis.vertical,
                itemCount: lista.length + 1,
                onPageChanged: (i) => setState(() => _actual = i),
                itemBuilder: (context, i) => i == lista.length
                    ? _fin(vacio: false)
                    : _tarjeta(lista[i], i),
              ),
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: widget.soloGuardados
                      ? const _BotonVolver()
                      : _BotonFiltro(
                          key: _claveBoton,
                          filtro: _filtro,
                          alTocar: _abrirDesdeBoton,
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

/// Botón del filtro, arriba a la izquierda: solo el ícono, con un punto
/// cuando hay algo elegido (así sabes que no estás viendo todo).
class _BotonFiltro extends StatelessWidget {
  final FiltroAportes filtro;
  final VoidCallback alTocar;

  const _BotonFiltro({super.key, required this.filtro, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x73000000),
      shape: const CircleBorder(side: BorderSide(color: ColoresApp.borde)),
      child: IconButton(
        tooltip: 'Filtrar',
        onPressed: alTocar,
        icon: Badge(
          isLabelVisible: filtro.activo,
          smallSize: 8,
          backgroundColor: ColoresApp.perfil,
          child: const Icon(Icons.tune),
        ),
      ),
    );
  }
}

/// En «Mis guardados» (pantalla aparte): volver al Perfil.
class _BotonVolver extends StatelessWidget {
  const _BotonVolver();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x73000000),
      shape: const CircleBorder(side: BorderSide(color: ColoresApp.borde)),
      child: IconButton(
        tooltip: 'Volver',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back),
      ),
    );
  }
}

/// Lo que se ve al final del scroll, o si el tema elegido está vacío:
/// pedir el tema y, para los docentes, animarse a subir el primero.
class FinDelScroll extends StatelessWidget {
  final bool vacio;
  final bool puedePedir;
  final bool pedido;
  final VoidCallback alPedir;
  final VoidCallback alOtroTema;

  const FinDelScroll({
    super.key,
    required this.vacio,
    required this.puedePedir,
    required this.pedido,
    required this.alPedir,
    required this.alOtroTema,
  });

  @override
  Widget build(BuildContext context) {
    final titulo = vacio
        ? 'Aún no hay aportes de este tema'
        : 'Ya viste todo por ahora';
    final texto = puedePedir
        ? 'Pídelo y avisamos a los docentes.'
        : 'Elige otro curso o tema arriba.';

    return _Aviso(
      icono: Icons.slideshow_outlined,
      titulo: titulo,
      texto: texto,
      children: [
        if (puedePedir)
          SizedBox(
            width: double.infinity,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: pedido
                  ? const OutlinedButton(
                      key: ValueKey('pedido'),
                      onPressed: null,
                      child: Text('Ya lo pediste'),
                    )
                  : FilledButton(
                      key: const ValueKey('pedir'),
                      onPressed: alPedir,
                      child: const Text('Pedir este tema'),
                    ),
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: alOtroTema,
            child: const Text('Ver otro tema'),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          '¿Eres docente? Anímate a subir el primero.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: ColoresApp.apagado),
        ),
      ],
    );
  }
}

/// Ya vio los de hoy: el scroll no sigue hasta mañana.
class PorHoy extends StatelessWidget {
  final int tope;

  const PorHoy({super.key, required this.tope});

  @override
  Widget build(BuildContext context) {
    return _Aviso(
      icono: Icons.bedtime_outlined,
      titulo: 'Por hoy es todo',
      texto: 'Viste $tope aportes. Vuelve mañana para ver más.',
    );
  }
}

/// El final de «Mis guardados».
class FinGuardados extends StatelessWidget {
  final bool vacio;

  const FinGuardados({super.key, required this.vacio});

  @override
  Widget build(BuildContext context) {
    return _Aviso(
      icono: Icons.bookmark_border,
      titulo: vacio ? 'Aún no guardaste nada' : 'Eso es todo lo que guardaste',
      texto: vacio
          ? 'Toca Guardar en un aporte y lo verás aquí.'
          : 'Sigue en el scroll de Aportes para guardar más.',
    );
  }
}

/// Ícono en un círculo, título, texto y (si hay) botones debajo.
class _Aviso extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  final List<Widget> children;

  const _Aviso({
    required this.icono,
    required this.titulo,
    required this.texto,
    this.children = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 80, 28, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0x24C084FC),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, size: 32, color: ColoresApp.perfil),
          ),
          const SizedBox(height: 16),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: ColoresApp.apagado),
          ),
          if (children.isNotEmpty) const SizedBox(height: 24),
          ...children,
        ],
      ),
    );
  }
}

class _Centro extends StatelessWidget {
  final String texto;
  final VoidCallback alReintentar;

  const _Centro({required this.texto, required this.alReintentar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(texto, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: alReintentar,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
