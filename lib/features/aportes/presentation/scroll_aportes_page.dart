import 'package:flutter/material.dart';

import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/vidrio_liquido.dart';
import '../domain/aporte.dart';
import '../domain/repositorio_aportes.dart';
import 'tarjeta_aporte.dart';
import 'ventana_filtro.dart';

/// El scroll de Aportes: video, PDF y fotos, uno por pantalla, de arriba
/// abajo. Arriba, el filtro; al final (o si un tema está vacío), pedir el
/// tema.
class ScrollAportesPage extends StatefulWidget {
  final RepositorioAportes repositorio;

  /// Los cursos del temario del alumno, con sus temas, para el filtro.
  final List<CursoDelFiltro> cursos;

  const ScrollAportesPage({
    super.key,
    required this.repositorio,
    required this.cursos,
  });

  @override
  State<ScrollAportesPage> createState() => _ScrollAportesPageState();
}

class _ScrollAportesPageState extends State<ScrollAportesPage> {
  late final Future<List<Aporte>> _aportes = widget.repositorio.publicados();
  final _paginas = PageController();
  var _filtro = FiltroAportes.todo;
  var _actual = 0;

  // Lo que el alumno hizo en esta sesión (en la parte 5 se guarda).
  final _meGusta = <String>{};
  final _guardados = <String>{};
  final _sinInteres = <String>{};
  final _pedidos = <String>{};

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _aviso(String texto, {SnackBarAction? accion}) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto), action: accion));
  }

  void _alternarMeGusta(String id) {
    setState(() {
      if (!_meGusta.remove(id)) _meGusta.add(id);
    });
  }

  void _guardar(Aporte a) {
    final guardado = !_guardados.contains(a.id);
    setState(() {
      if (guardado) {
        _guardados.add(a.id);
      } else {
        _guardados.remove(a.id);
      }
    });
    if (guardado) _aviso('Guardado. Lo encuentras en tu perfil.');
  }

  void _descargar() {
    _aviso('Las descargas llegan con los aportes de verdad.');
  }

  Future<void> _abrirFiltro(List<Aporte> visibles, Rect origen) async {
    final elegido = await abrirFiltro(
      context,
      origen: origen,
      aportes: visibles,
      cursos: widget.cursos,
      actual: _filtro,
    );
    if (elegido == null || !mounted) return;
    setState(() {
      _filtro = elegido;
      _actual = 0;
    });
    if (_paginas.hasClients) _paginas.jumpToPage(0);
  }

  /// El filtro nace del botón: se mide dónde está en la pantalla.
  final _claveBoton = GlobalKey();

  void _abrirDesdeBoton(List<Aporte> visibles) {
    final caja = _claveBoton.currentContext?.findRenderObject();
    if (caja is! RenderBox) return;
    _abrirFiltro(visibles, caja.localToGlobal(Offset.zero) & caja.size);
  }

  String get _clavePedido => '${_filtro.curso}/${_filtro.tema}';

  void _pedir() {
    setState(() => _pedidos.add(_clavePedido));
    _aviso('Listo. Avisamos a los docentes que pediste este tema.');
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
        setState(() => _sinInteres.add(a.docenteUid));
        _aviso(
          'No verás más aportes de ${a.docenteNombre}.',
          accion: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => setState(() => _sinInteres.remove(a.docenteUid)),
          ),
        );
      case 'reportar':
        _aviso('Gracias. El equipo de Sinchi lo va a revisar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Aporte>>(
      future: _aportes,
      builder: (context, foto) {
        if (foto.hasError) {
          return const _Centro(texto: 'No se pudieron cargar los aportes.');
        }
        final todos = foto.data;
        if (todos == null) {
          return const Center(child: CircularProgressIndicator());
        }
        bool interesa(Aporte a) => !_sinInteres.contains(a.docenteUid);
        final visibles = todos.where(interesa).toList();
        final lista = visibles.where(_filtro.acepta).toList();
        final pedido = _pedidos.contains(_clavePedido);

        return Stack(
          fit: StackFit.expand,
          children: [
            if (lista.isEmpty)
              FinDelScroll(
                vacio: true,
                puedePedir: _filtro.tieneTema,
                pedido: pedido,
                alPedir: _pedir,
                alOtroTema: () => _abrirDesdeBoton(visibles),
              )
            else
              PageView.builder(
                controller: _paginas,
                scrollDirection: Axis.vertical,
                itemCount: lista.length + 1,
                onPageChanged: (i) => setState(() => _actual = i),
                itemBuilder: (context, i) {
                  if (i == lista.length) {
                    return FinDelScroll(
                      vacio: false,
                      puedePedir: _filtro.tieneTema,
                      pedido: pedido,
                      alPedir: _pedir,
                      alOtroTema: () => _abrirDesdeBoton(visibles),
                    );
                  }
                  final a = lista[i];
                  return TarjetaAporte(
                    key: ValueKey(a.id),
                    aporte: a,
                    activa: i == _actual,
                    meGusta: _meGusta.contains(a.id),
                    guardado: _guardados.contains(a.id),
                    alMeGusta: () => _alternarMeGusta(a.id),
                    alGuardar: () => _guardar(a),
                    alDescargar: _descargar,
                    alMas: () => _abrirMas(a),
                  );
                },
              ),
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: _BotonFiltro(
                    key: _claveBoton,
                    filtro: _filtro,
                    alTocar: () => _abrirDesdeBoton(visibles),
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
            child: const Icon(
              Icons.slideshow_outlined,
              size: 32,
              color: ColoresApp.perfil,
            ),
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
          const SizedBox(height: 24),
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
      ),
    );
  }
}

class _Centro extends StatelessWidget {
  final String texto;

  const _Centro({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(texto, textAlign: TextAlign.center),
      ),
    );
  }
}
