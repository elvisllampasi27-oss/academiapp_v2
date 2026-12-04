import 'package:flutter/material.dart';

import '../../../core/presentation/colores_app.dart';
import '../domain/aporte.dart';
import '../domain/configuracion_aportes.dart';
import '../domain/subida_aporte.dart';
import 'subir_aporte_page.dart';

/// La zona de Aportes del docente: lo que ya subió (con su estado) y el
/// botón para subir otro.
class AportesDocentePage extends StatefulWidget {
  final String uid;
  final RepositorioSubidaAportes repositorio;
  final Future<ConfiguracionAportes> Function() configuracion;
  final Future<List<CursoDelFiltro>> Function() cursos;
  final ElegirArchivos elegir;

  const AportesDocentePage({
    super.key,
    required this.uid,
    required this.repositorio,
    required this.configuracion,
    required this.cursos,
    required this.elegir,
  });

  @override
  State<AportesDocentePage> createState() => _AportesDocentePageState();
}

class _AportesDocentePageState extends State<AportesDocentePage> {
  late final Future<ConfiguracionAportes> _config = widget.configuracion();
  late final Stream<List<MiAporte>> _mios = widget.repositorio.misAportes(
    widget.uid,
  );

  Future<void> _subir(ConfiguracionAportes config) async {
    final tipo = await showModalBottomSheet<TipoAporte>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final tipo in TipoAporte.values)
              ListTile(
                leading: Icon(iconoDeTipo(tipo)),
                title: Text(tipo.etiqueta),
                subtitle: Text(_limite(tipo, config)),
                onTap: () => Navigator.of(context).pop(tipo),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (tipo == null || !mounted) return;
    final enviado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SubirAportePage(
          tipo: tipo,
          repositorio: widget.repositorio,
          config: config,
          cursos: widget.cursos,
          elegir: widget.elegir,
        ),
      ),
    );
    if (enviado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enviado. Lo revisaremos pronto.')),
      );
    }
  }

  static String _limite(TipoAporte tipo, ConfiguracionAportes c) {
    return switch (tipo) {
      TipoAporte.video => 'Hasta ${duracionTexto(c.maxSegVideo)} min',
      TipoAporte.pdf => 'Hasta ${c.maxBytesPdf ~/ 1000000} MB',
      TipoAporte.fotos => 'Hasta ${c.maxFotos} fotos',
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConfiguracionAportes>(
      future: _config,
      builder: (context, foto) {
        final config = foto.data;
        final abierto = config?.activo == true;
        return Scaffold(
          appBar: AppBar(title: const Text('Mis aportes')),
          floatingActionButton: abierto
              ? FloatingActionButton.extended(
                  onPressed: () => _subir(config!),
                  icon: const Icon(Icons.add),
                  label: const Text('Subir'),
                )
              : null,
          body: switch (foto.connectionState) {
            ConnectionState.done when !abierto => const _Aviso(
              'Aportes todavía no está abierto. Te avisaremos.',
            ),
            ConnectionState.done => _Lista(mios: _mios),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }
}

class _Lista extends StatelessWidget {
  final Stream<List<MiAporte>> mios;

  const _Lista({required this.mios});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MiAporte>>(
      stream: mios,
      builder: (context, foto) {
        if (foto.hasError) {
          return const _Aviso('No se pudo cargar tu lista.');
        }
        final lista = foto.data;
        if (lista == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (lista.isEmpty) {
          return const _Aviso('Aún no subiste aportes. Toca «Subir».');
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => _Fila(aporte: lista[i]),
        );
      },
    );
  }
}

const _verde = Color(0x264ADE80);
const _naranja = Color(0x26FB923C);
const _gris = Color(0x1FFFFFFF);

class _Fila extends StatelessWidget {
  final MiAporte aporte;

  const _Fila({required this.aporte});

  @override
  Widget build(BuildContext context) {
    final (fondo, texto) = switch (aporte.estado) {
      EstadoAporte.aprobada => (_verde, ColoresApp.inicio),
      EstadoAporte.rechazada => (_naranja, ColoresApp.examenes),
      EstadoAporte.descartada => (_naranja, ColoresApp.examenes),
      _ => (_gris, ColoresApp.apagado),
    };
    final motivo = aporte.motivo;
    final lugar = '${aporte.curso} · ${aporte.tema}';
    return Card(
      child: ListTile(
        leading: Icon(iconoDeTipo(aporte.tipo)),
        title: Text(aporte.titulo),
        subtitle: Text(motivo == null ? lugar : '$lugar\n$motivo'),
        isThreeLine: motivo != null,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            aporte.estado.etiqueta,
            style: TextStyle(fontSize: 12, color: texto),
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  final String texto;

  const _Aviso(this.texto);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: ColoresApp.apagado, fontSize: 16),
        ),
      ),
    );
  }
}
