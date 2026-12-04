import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/enlaces.dart';
import '../../../core/presentation/colores_app.dart';
import '../domain/aporte.dart';
import '../domain/configuracion_aportes.dart';
import '../domain/subida_aporte.dart';
import 'archivo_local.dart';

/// Lo que elige el docente (en las pruebas, archivos de mentira).
typedef ElegirArchivos = Future<List<ArchivoElegido>> Function(
  TipoAporte tipo,
  bool camara,
);

IconData iconoDeTipo(TipoAporte tipo) => switch (tipo) {
  TipoAporte.video => Icons.slideshow_outlined,
  TipoAporte.pdf => Icons.description_outlined,
  TipoAporte.fotos => Icons.photo_library_outlined,
};

/// Subir un aporte: elegir el archivo, verlo, completar los datos y enviar.
/// Si se corta, «Reintentar» usa el mismo id: no gasta otra cuota ni vuelve
/// a subir lo que ya llegó.
class SubirAportePage extends StatefulWidget {
  final TipoAporte tipo;
  final RepositorioSubidaAportes repositorio;
  final ConfiguracionAportes config;
  final Future<List<CursoDelFiltro>> Function() cursos;
  final ElegirArchivos elegir;

  const SubirAportePage({
    super.key,
    required this.tipo,
    required this.repositorio,
    required this.config,
    required this.cursos,
    required this.elegir,
  });

  @override
  State<SubirAportePage> createState() => _SubirAportePageState();
}

class _SubirAportePageState extends State<SubirAportePage> {
  var _aporteId = nuevoAporteId();
  late final Future<List<CursoDelFiltro>> _cursos = widget.cursos();
  late final Future<List<TemaPedido>> _temasPedidos = _leerPedidos();
  final _titulo = TextEditingController();
  final _temaOtros = TextEditingController();
  final _descripcion = TextEditingController();

  var _archivos = <ArchivoElegido>[];
  VideoPlayerController? _video;
  int? _duracion;
  String? _curso;
  String? _tema;
  var _acepta = false;

  var _enviando = false;
  var _pedido = false;
  final _subidos = <String>{};
  double _progreso = 0;
  String _etapa = '';
  String? _error;

  @override
  void dispose() {
    _titulo.dispose();
    _temaOtros.dispose();
    _descripcion.dispose();
    _video?.dispose();
    super.dispose();
  }

  Future<void> _elegir({bool camara = false}) async {
    final elegidos = await widget.elegir(widget.tipo, camara);
    if (elegidos.isEmpty || !mounted) return;
    VideoPlayerController? video;
    int? duracion;
    if (widget.tipo == TipoAporte.video) {
      video = controladorLocal(elegidos.first.ruta);
      try {
        await video.initialize();
        duracion = (video.value.duration.inMilliseconds / 1000).ceil();
      } catch (_) {
        // Si no se puede leer aquí, el servidor igual lo revisa.
      }
    }
    if (!mounted) {
      await video?.dispose();
      return;
    }
    final anterior = _video;
    setState(() {
      _archivos = elegidos;
      _video = video;
      _duracion = duracion;
      _error = null;
      // Otro archivo es otro aporte: no se mezcla con lo que ya se pidió.
      if (_pedido) {
        _aporteId = nuevoAporteId();
        _pedido = false;
        _subidos.clear();
      }
    });
    await anterior?.dispose();
  }

  String get _temaFinal =>
      _curso == cursoOtros ? _temaOtros.text.trim() : (_tema ?? '');

  String? get _problemaArchivo => problemaDeArchivos(
    tipo: widget.tipo,
    archivos: _archivos,
    config: widget.config,
    duracionSeg: _duracion,
  );

  String? get _problema {
    final archivo = _problemaArchivo;
    if (archivo != null) return archivo;
    if (_titulo.text.trim().length < 3) return 'Ponle un título.';
    if (_curso == null) return 'Elige el curso.';
    if (_temaFinal.length < 2) return 'Elige el tema.';
    if (!_acepta) return 'Acepta las reglas para enviar.';
    return null;
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _error = null;
      _progreso = 0;
      _etapa = 'Preparando…';
    });
    try {
      final total = _archivos.fold<int>(0, (suma, a) => suma + a.bytes);
      final pedido = PedidoSubida(
        aporteId: _aporteId,
        tipo: widget.tipo,
        titulo: _titulo.text.trim(),
        descripcion: _descripcion.text.trim(),
        curso: _curso!,
        tema: _temaFinal,
        bytes: total,
        duracionSeg: _duracion ?? 0,
        fotos: widget.tipo == TipoAporte.fotos ? _archivos.length : 0,
        hash: await huellaDe(_archivos),
        terminosVersion: widget.config.terminosVersion,
      );
      final ticket = await widget.repositorio.pedir(pedido);
      _pedido = true;
      final n = ticket.rutas.length;
      for (var i = 0; i < n; i++) {
        final ruta = ticket.rutas[i];
        if (_subidos.contains(ruta)) continue;
        if (!mounted) return;
        final etapa = n == 1 ? 'Subiendo…' : 'Subiendo ${i + 1} de $n…';
        setState(() => _etapa = etapa);
        await widget.repositorio.subir(ruta, _archivos[i], (p) {
          if (mounted) setState(() => _progreso = (i + p) / n);
        });
        _subidos.add(ruta);
      }
      if (mounted) setState(() => _etapa = 'Confirmando…');
      await widget.repositorio.confirmar(ticket.aporteId);
      if (mounted) Navigator.of(context).pop(true);
    } on ErrorSubida catch (e) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _error = e.mensaje;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _enviando = false;
          _error = 'Algo falló. Revisa tu conexión y reintenta.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final problema = _problema;
    final problemaArchivo = _archivos.isEmpty ? null : _problemaArchivo;
    final boton = _error == null ? 'Enviar a revisión' : 'Reintentar';

    return Scaffold(
      appBar: AppBar(title: Text('Subir ${widget.tipo.etiqueta}')),
      body: AbsorbPointer(
        absorbing: _enviando,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _vistaPrevia(),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _elegir,
                  icon: Icon(iconoDeTipo(widget.tipo)),
                  label: Text(_archivos.isEmpty ? 'Elegir' : 'Cambiar'),
                ),
                if (widget.tipo == TipoAporte.video)
                  OutlinedButton.icon(
                    onPressed: () => _elegir(camara: true),
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Grabar'),
                  ),
              ],
            ),
            if (problemaArchivo != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  problemaArchivo,
                  style: const TextStyle(color: ColoresApp.naranja),
                ),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _titulo,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Título',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            _cursoYTema(),
            const SizedBox(height: 12),
            TextField(
              controller: _descripcion,
              maxLength: 280,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
              ),
            ),
            CheckboxListTile(
              value: _acepta,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) => setState(() => _acepta = v ?? false),
              title: const Text(
                'El material es mío. Está enfocado en un tema y no tiene '
                'menores, música ni imágenes con derechos de otros.',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(enlaceReglasAportes),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Leer las reglas de Aportes'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_enviando) ...[
                LinearProgressIndicator(value: _progreso),
                const SizedBox(height: 6),
                Text(_etapa, textAlign: TextAlign.center),
                const SizedBox(height: 8),
              ],
              if (_error case final error? when !_enviando)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: ColoresApp.naranja),
                  ),
                ),
              FilledButton(
                onPressed: _enviando || problema != null ? null : _enviar,
                child: Text(boton),
              ),
              if (problema != null && !_enviando && _archivos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    problema,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: ColoresApp.apagado),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sin conexión, simplemente no se muestran.
  Future<List<TemaPedido>> _leerPedidos() async {
    try {
      return await widget.repositorio.temasPedidos();
    } catch (_) {
      return const [];
    }
  }

  void _usarPedido(TemaPedido p) {
    setState(() {
      _curso = p.curso;
      if (p.curso == cursoOtros) {
        _tema = null;
        _temaOtros.text = p.tema;
      } else {
        _tema = p.tema;
      }
    });
  }

  /// Los temas que piden los alumnos: un toque llena curso y tema.
  Widget _pedidos(List<CursoDelFiltro> cursos) {
    return FutureBuilder<List<TemaPedido>>(
      future: _temasPedidos,
      builder: (context, foto) {
        bool existe(TemaPedido p) =>
            p.curso == cursoOtros ||
            cursos.any((c) => c.nombre == p.curso && c.temas.contains(p.tema));
        final pedidos = (foto.data ?? const <TemaPedido>[]).where(existe);
        if (pedidos.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lo que piden los alumnos',
                style: TextStyle(fontSize: 13, color: ColoresApp.apagado),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in pedidos)
                    ActionChip(
                      avatar: const Icon(Icons.trending_up, size: 16),
                      label: Text('${p.tema} · ${p.pedidos}'),
                      tooltip: p.curso,
                      onPressed: () => _usarPedido(p),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cursoYTema() {
    return FutureBuilder<List<CursoDelFiltro>>(
      future: _cursos,
      builder: (context, foto) {
        final cursos = foto.data ?? const <CursoDelFiltro>[];
        final elegido = cursos.where((c) => c.nombre == _curso).firstOrNull;
        return Column(
          children: [
            _pedidos(cursos),
            DropdownButtonFormField<String>(
              // Cambia si se elige un tema pedido.
              key: ValueKey('curso-$_curso'),
              initialValue: _curso,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Curso'),
              items: [
                for (final c in cursos)
                  DropdownMenuItem(value: c.nombre, child: Text(c.nombre)),
                const DropdownMenuItem(
                  value: cursoOtros,
                  child: Text(cursoOtros),
                ),
              ],
              onChanged: (c) => setState(() {
                _curso = c;
                _tema = null;
              }),
            ),
            const SizedBox(height: 12),
            if (_curso == cursoOtros)
              TextField(
                controller: _temaOtros,
                maxLength: 80,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tema (por ejemplo, Repaso general)',
                  counterText: '',
                ),
              )
            else
              DropdownButtonFormField<String>(
                // Al cambiar de curso, el tema vuelve a vacío.
                key: ValueKey('tema-$_curso-$_tema'),
                initialValue: _tema,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tema'),
                items: [
                  for (final t in elegido?.temas ?? const <String>[])
                    DropdownMenuItem(
                      value: t,
                      child: Text(t, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: elegido == null
                    ? null
                    : (t) => setState(() => _tema = t),
              ),
          ],
        );
      },
    );
  }

  Widget _vistaPrevia() {
    if (_archivos.isEmpty) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ColoresApp.borde),
        ),
        alignment: Alignment.center,
        child: Icon(
          iconoDeTipo(widget.tipo),
          size: 48,
          color: ColoresApp.tenue,
        ),
      );
    }
    return switch (widget.tipo) {
      TipoAporte.video => _previaVideo(),
      TipoAporte.pdf => Card(
        child: ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: Text(_archivos.first.nombre, overflow: TextOverflow.ellipsis),
          subtitle: Text(_mb(_archivos.first.bytes)),
        ),
      ),
      TipoAporte.fotos => SizedBox(
        height: 140,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _archivos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) => ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 105, child: imagenLocal(_archivos[i].ruta)),
          ),
        ),
      ),
    };
  }

  Widget _previaVideo() {
    final video = _video;
    final duracion = _duracion;
    final cabe = duracion == null || duracion <= widget.config.maxSegVideo;
    final listo = video != null && video.value.isInitialized;
    final Widget pantalla;
    if (video != null && listo) {
      pantalla = GestureDetector(
        onTap: () => setState(() {
          if (video.value.isPlaying) {
            video.pause();
          } else {
            video.play();
          }
        }),
        child: Center(
          child: AspectRatio(
            aspectRatio: video.value.aspectRatio,
            child: VideoPlayer(video),
          ),
        ),
      );
    } else {
      pantalla = const Center(child: Icon(Icons.slideshow_outlined, size: 48));
    }

    return Column(
      children: [
        SizedBox(height: 280, child: pantalla),
        const SizedBox(height: 8),
        if (duracion != null)
          Text(
            'Dura ${duracionTexto(duracion)} de '
            '${duracionTexto(widget.config.maxSegVideo)} · '
            '${_mb(_archivos.first.bytes)}',
            style: TextStyle(
              color: cabe ? ColoresApp.inicio : ColoresApp.naranja,
              fontWeight: FontWeight.w700,
            ),
          ),
        if (listo)
          const Text(
            'Toca el video para verlo',
            style: TextStyle(color: ColoresApp.apagado, fontSize: 12),
          ),
      ],
    );
  }

  static String _mb(int bytes) => '${(bytes / 1000000).toStringAsFixed(1)} MB';
}
