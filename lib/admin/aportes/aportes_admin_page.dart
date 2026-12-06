import 'package:flutter/material.dart';

import '../animacion_panel.dart';
import '../../features/aportes/domain/aporte.dart';
import '../../features/aportes/domain/configuracion_aportes.dart';
import '../../features/aportes/domain/subida_aporte.dart';
import '../docentes/docentes_page.dart';
import '../estudiantes/modelo_estudiantes.dart';
import '../tema_panel.dart';
import '../widgets_panel.dart';
import 'modelo_aportes_admin.dart';
import 'repositorio_aportes_admin.dart';

const _motivosRechazo = [
  'No corresponde al curso o al tema.',
  'El audio o la imagen no se entienden.',
  'Tiene un error en la explicación.',
  'Es publicidad de otra academia.',
];

const _motivosOcultar = [
  'Lo reportaron varios alumnos.',
  'Tiene un error en la explicación.',
];

/// Con Aportes encendido, los docentes aprobados suben aunque el scroll lo
/// vean solo los administradores.
const _suben = 'Los docentes aprobados ya pueden subir.';

/// Para quién está encendido el scroll de Aportes.
enum _Publico {
  soloYo('Solo administradores'),
  diez('10 % de alumnos'),
  mitad('50 % de alumnos'),
  todos('Todos');

  final String etiqueta;

  const _Publico(this.etiqueta);

  static _Publico de(ConfiguracionAportes c) {
    if (c.soloAdmin) return _Publico.soloYo;
    if (c.porcentaje >= 100) return _Publico.todos;
    return c.porcentaje >= 50 ? _Publico.mitad : _Publico.diez;
  }

  (bool, int) get valores => switch (this) {
    _Publico.soloYo => (true, 0),
    _Publico.diez => (false, 10),
    _Publico.mitad => (false, 50),
    _Publico.todos => (false, 100),
  };
}

/// Tablero de Aportes: lo que suben los docentes aprobados se mira aquí y
/// se publica en el scroll de los alumnos, o no. Arriba, el interruptor.
class AportesAdminPage extends StatefulWidget {
  final RepositorioAportesAdmin repositorio;
  final AbrirEnlacePanel abrirEnlace;
  final DateTime Function() ahora;

  const AportesAdminPage({
    super.key,
    required this.repositorio,
    this.abrirEnlace = abrirEnPestana,
    this.ahora = DateTime.now,
  });

  @override
  State<AportesAdminPage> createState() => _AportesAdminPageState();
}

class _AportesAdminPageState extends State<AportesAdminPage> {
  late Future<(List<AporteRevision>, ConfiguracionAportes)> _datos = _leer();
  ColumnaTablero _columna = ColumnaTablero.porRevisar;
  String? _elegidoId;
  bool _ocupado = false;

  Future<(List<AporteRevision>, ConfiguracionAportes)> _leer() async {
    final r = widget.repositorio;
    final config = r.configuracion();
    return (await r.aportes(), await config);
  }

  void _recargar() => setState(() => _datos = _leer());

  Future<void> _hacer(Future<void> Function() accion, String hecho) async {
    setState(() => _ocupado = true);
    try {
      await accion();
      if (!mounted) return;
      avisarPanel(context, hecho);
      _recargar();
    } catch (e) {
      if (mounted) avisarPanel(context, 'No se pudo: $e');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _decidir(AporteRevision a, AccionAporte accion) async {
    String? motivo;
    if (accion.pideMotivo) {
      motivo = await pedirTexto(
        context,
        titulo: accion.etiqueta,
        etiqueta: 'Motivo (lo ve el docente)',
        confirmar: accion.etiqueta,
        sugerencias: accion == AccionAporte.ocultar
            ? _motivosOcultar
            : _motivosRechazo,
      );
      if (motivo == null) return;
    }
    await _hacer(
      () => widget.repositorio.decidir(a.id, accion, motivo: motivo),
      switch (accion) {
        AccionAporte.aprobar => 'Publicado en el scroll.',
        AccionAporte.rechazar => 'No se publicó. El docente verá el motivo.',
        AccionAporte.ocultar => 'Oculto del scroll.',
        AccionAporte.reabrir => 'Volvió a «Por revisar».',
      },
    );
  }

  Future<void> _guardar(
    ConfiguracionAportes actual, {
    bool? activo,
    _Publico? publico,
  }) async {
    final (soloAdmin, porcentaje) = (publico ?? _Publico.de(actual)).valores;
    final nueva = ConfiguracionAportes.desdeMapa({
      ...actual.aMapa(),
      'activo': activo ?? actual.activo,
      'soloAdmin': soloAdmin,
      'porcentaje': porcentaje,
    });
    await _hacer(
      () => widget.repositorio.guardarConfiguracion(nueva),
      nueva.activo
          ? 'Aportes: ${_Publico.de(nueva).etiqueta}.'
          : 'Aportes apagado.',
    );
  }

  Future<void> _abrir(Uri enlace) async {
    final abierto = await widget.abrirEnlace(enlace);
    if (!abierto && mounted) avisarPanel(context, 'No se pudo abrir.');
  }

  @override
  Widget build(BuildContext context) {
    return FuturoPanel<(List<AporteRevision>, ConfiguracionAportes)>(
      futuro: _datos,
      onReintentar: _recargar,
      builder: (context, datos) {
        final (todos, config) = datos;
        final lista = [...todos.where((a) => columnaDe(a.estado) == _columna)];
        final elegido =
            lista.where((a) => a.id == _elegidoId).firstOrNull ??
            lista.firstOrNull;
        return PaginaPanel(
          children: [
            EncabezadoPanel(
              titulo: 'Aportes',
              subtitulo:
                  'Videos, PDF y fotos que suben los docentes. Revisa cada '
                  'uno antes de publicarlo en el scroll.',
              acciones: [
                OutlinedButton.icon(
                  onPressed: _recargar,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Actualizar'),
                ),
              ],
            ),
            _Interruptor(
              config: config,
              ocupado: _ocupado,
              onActivo: (v) => _guardar(config, activo: v),
              onPublico: (p) => _guardar(config, publico: p),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in ColumnaTablero.values)
                  ChoiceChip(
                    label: Text(
                      '${c.titulo} · '
                      '${todos.where((a) => columnaDe(a.estado) == c).length}',
                    ),
                    selected: _columna == c,
                    onSelected: (_) => setState(() {
                      _columna = c;
                      _elegidoId = null;
                    }),
                  ),
              ],
            ),
            if (elegido == null)
              TarjetaPanel(
                child: Text(
                  _columna == ColumnaTablero.porRevisar
                      ? 'No hay aportes por revisar.'
                      : 'No hay aportes aquí.',
                  style: TextStyle(color: PaletaPanel.de(context).apagado),
                ),
              )
            else
              DosColumnas(
                flexPrincipal: 5,
                flexLateral: 4,
                principal: ColumnaPanel(
                  espacio: 10,
                  children: [
                    for (final (i, a) in lista.indexed)
                      FilaEntrante(
                        indice: i,
                        child: _FilaAporte(
                          aporte: a,
                          elegido: a.id == elegido.id,
                          ahora: widget.ahora(),
                          onTap: () => setState(() => _elegidoId = a.id),
                        ),
                      ),
                  ],
                ),
                lateral: _Detalle(
                  key: ValueKey(elegido.id),
                  aporte: elegido,
                  repositorio: widget.repositorio,
                  ahora: widget.ahora(),
                  ocupado: _ocupado,
                  onAccion: (accion) => _decidir(elegido, accion),
                  onAbrir: _abrir,
                ),
              ),
            _Ranking(todos: todos),
          ],
        );
      },
    );
  }
}

class _Interruptor extends StatelessWidget {
  final ConfiguracionAportes config;
  final bool ocupado;
  final ValueChanged<bool> onActivo;
  final ValueChanged<_Publico> onPublico;

  const _Interruptor({
    required this.config,
    required this.ocupado,
    required this.onActivo,
    required this.onPublico,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    final publico = _Publico.de(config);
    return TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: config.activo,
            onChanged: ocupado ? null : onActivo,
            title: const Text('Scroll de Aportes encendido'),
            subtitle: Text(
              config.activo
                  ? 'Lo ven: ${publico.etiqueta.toLowerCase()}. $_suben'
                  : 'Apagado: nadie lo ve y los docentes no pueden subir.',
              style: TextStyle(color: p.apagado, fontSize: 13),
            ),
          ),
          if (config.activo) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in _Publico.values)
                  ChoiceChip(
                    label: Text(o.etiqueta),
                    selected: o == publico,
                    onSelected: ocupado ? null : (_) => onPublico(o),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

IconData _iconoDe(TipoAporte tipo) => switch (tipo) {
  TipoAporte.video => Icons.play_circle_outline,
  TipoAporte.pdf => Icons.picture_as_pdf_outlined,
  TipoAporte.fotos => Icons.photo_library_outlined,
};

TonoInsignia _tonoDe(EstadoAporte estado) => switch (estado) {
  EstadoAporte.pendiente => TonoInsignia.acento,
  EstadoAporte.aprobada => TonoInsignia.secundario,
  EstadoAporte.oculta => TonoInsignia.alerta,
  _ => TonoInsignia.gris,
};

class _FilaAporte extends StatelessWidget {
  final AporteRevision aporte;
  final bool elegido;
  final DateTime ahora;
  final VoidCallback onTap;

  const _FilaAporte({
    required this.aporte,
    required this.elegido,
    required this.ahora,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    final a = aporte;
    return Material(
      color: elegido ? const Color(0x12FFFFFF) : PaletaPanel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: elegido ? p.acento.withValues(alpha: 0.6) : PaletaPanel.borde,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(_iconoDe(a.tipo), color: p.apagado),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${a.docenteNombre} · ${a.curso} · ${a.tema}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.apagado, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (a.estado == EstadoAporte.oculta)
                Insignia(a.estado.etiqueta, tono: _tonoDe(a.estado))
              else if (a.creadoEn case final creado?)
                Text(
                  haceCuanto(creado, ahora),
                  style: TextStyle(color: p.tenue, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detalle del aporte elegido: lo que subió, los datos que midió el
/// servidor y los botones. Los enlaces se piden al abrirlo.
class _Detalle extends StatefulWidget {
  final AporteRevision aporte;
  final RepositorioAportesAdmin repositorio;
  final DateTime ahora;
  final bool ocupado;
  final ValueChanged<AccionAporte> onAccion;
  final ValueChanged<Uri> onAbrir;

  const _Detalle({
    super.key,
    required this.aporte,
    required this.repositorio,
    required this.ahora,
    required this.ocupado,
    required this.onAccion,
    required this.onAbrir,
  });

  @override
  State<_Detalle> createState() => _DetalleState();
}

class _DetalleState extends State<_Detalle> {
  late final _enlaces = widget.repositorio.enlaces(widget.aporte.id);

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    final a = widget.aporte;
    return TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TituloTarjeta(
            a.titulo,
            extra: Insignia(a.estado.etiqueta, tono: _tonoDe(a.estado)),
          ),
          FutureBuilder<List<String>>(
            future: _enlaces,
            builder: (context, s) => _VistaArchivos(
              tipo: a.tipo,
              enlaces: s.data,
              error: s.hasError,
              onAbrir: widget.onAbrir,
            ),
          ),
          const SizedBox(height: 12),
          if (a.descripcion.isNotEmpty) ...[
            Text(a.descripcion, style: TextStyle(color: p.apagado)),
            const SizedBox(height: 8),
          ],
          FilaDato('Docente', a.docenteNombre),
          FilaDato('Curso · tema', '${a.curso} · ${a.tema}'),
          FilaDato('Archivo', a.medida),
          if (a.creadoEn case final creado?)
            FilaDato(
              'Enviado',
              '${fechaPanel(creado)} · ${haceCuanto(creado, widget.ahora)}',
            ),
          if (a.motivo case final motivo?) FilaDato('Motivo', motivo),
          if (a.estadoDescarga case final descarga?)
            FilaDato('Descarga', descarga),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final accion in accionesPara(a.estado))
                if (accion == AccionAporte.aprobar)
                  FilledButton.icon(
                    onPressed: widget.ocupado
                        ? null
                        : () => widget.onAccion(accion),
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(accion.etiqueta),
                  )
                else
                  OutlinedButton(
                    onPressed: widget.ocupado
                        ? null
                        : () => widget.onAccion(accion),
                    child: Text(accion.etiqueta),
                  ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Si lo reportan los alumnos, el reporte llega a "Reportes de la '
            'app".',
            style: TextStyle(color: p.tenue, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// El video o el PDF se abren en otra pestaña; las fotos se ven aquí.
class _VistaArchivos extends StatelessWidget {
  final TipoAporte tipo;
  final List<String>? enlaces;
  final bool error;
  final ValueChanged<Uri> onAbrir;

  const _VistaArchivos({
    required this.tipo,
    required this.enlaces,
    required this.error,
    required this.onAbrir,
  });

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    final lista = enlaces;
    if (error) {
      return Text(
        'No se pudieron leer los archivos.',
        style: TextStyle(color: p.alerta),
      );
    }
    if (lista == null) return const LinearProgressIndicator();
    if (lista.isEmpty) {
      return Text('Sin archivos.', style: TextStyle(color: p.tenue));
    }
    if (tipo != TipoAporte.fotos) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => onAbrir(Uri.parse(lista.first)),
          icon: Icon(_iconoDe(tipo), size: 18),
          label: Text(tipo == TipoAporte.video ? 'Ver video' : 'Abrir PDF'),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final enlace in lista)
          InkWell(
            onTap: () => onAbrir(Uri.parse(enlace)),
            borderRadius: BorderRadius.circular(8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox.square(
                dimension: 84,
                child: Image.network(
                  enlace,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: PaletaPanel.linea),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Docentes con más aportes publicados: la base para la beca.
class _Ranking extends StatelessWidget {
  final List<AporteRevision> todos;

  const _Ranking({required this.todos});

  @override
  Widget build(BuildContext context) {
    final p = PaletaPanel.de(context);
    final ranking = docentesConMasPublicados(todos);
    return TarjetaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TituloTarjeta('Docentes con más publicados'),
          if (ranking.isEmpty)
            Text(
              'Todavía nadie tiene aportes publicados.',
              style: TextStyle(color: p.tenue),
            ),
          for (final (i, (nombre, cuantos)) in ranking.indexed)
            FilaDato('${i + 1}. $nombre', '$cuantos publicados'),
        ],
      ),
    );
  }
}
