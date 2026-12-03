import 'package:flutter/material.dart';

import '../../../../core/presentation/colores_app.dart';
import '../../../../core/presentation/texto_con_latex.dart';
import '../../domain/entities/examen.dart';
import '../../domain/repositories/repositorio_examenes.dart';
import '../../domain/repositories/servicio_examenes.dart';
import '../../../../core/presentation/imagen_figura.dart';
import '../widgets/opcion_examen.dart';
import '../../../../core/presentation/animaciones.dart';
import '../../../../core/presentation/carga_puma.dart';

/// Reportar la pregunta que se está viendo.
typedef ReportarPreguntaExamen = void Function(
  BuildContext context,
  ExamenPasado examen,
  PreguntaExamen pregunta,
);

/// Examen pasado en modo práctica: respondes y ves al instante si acertaste,
/// la correcta y la solución.
class PracticaExamenPage extends StatefulWidget {
  final ExamenPasado examen;
  final RepositorioExamenes repositorio;
  final ServicioExamenes servicio;

  /// Reportar la pregunta que se está viendo (clave equivocada, figura que
  /// no carga…). Lo compone quien abre la pantalla.
  final ReportarPreguntaExamen? onReportar;

  const PracticaExamenPage({
    super.key,
    required this.examen,
    required this.repositorio,
    required this.servicio,
    this.onReportar,
  });

  @override
  State<PracticaExamenPage> createState() => _PracticaExamenPageState();
}

class _PracticaExamenPageState extends State<PracticaExamenPage> {
  late Future<List<PreguntaExamen>> _preguntas = widget.repositorio.preguntas(
    widget.examen.id,
  );

  int _indice = 0;
  int _aciertos = 0;
  bool _terminado = false;

  String? _elegida;
  RevisionPregunta? _revision;
  bool _revisando = false;
  String? _error;

  Future<void> _responder(PreguntaExamen pregunta, String opcionId) async {
    setState(() {
      _elegida = opcionId;
      _revisando = true;
      _error = null;
    });

    try {
      final revision = await widget.servicio.revisar(
        preguntaId: pregunta.id,
        opcionId: opcionId,
      );
      if (!mounted) return;
      setState(() {
        _revision = revision;
        if (revision.esCorrecta) _aciertos++;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _elegida = null;
        _error = e is ErrorExamen
            ? e.mensaje
            : 'Ocurrió un error. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) setState(() => _revisando = false);
    }
  }

  void _siguiente(int total) {
    setState(() {
      if (_indice + 1 >= total) {
        _terminado = true;
      } else {
        _indice++;
      }
      _elegida = null;
      _revision = null;
      _error = null;
    });
  }

  EstadoOpcion _estadoDe(OpcionExamen opcion) {
    final revision = _revision;
    if (revision == null) {
      return opcion.id == _elegida ? EstadoOpcion.elegida : EstadoOpcion.normal;
    }
    if (opcion.id == revision.opcionCorrectaId) return EstadoOpcion.correcta;
    if (opcion.id == _elegida) return EstadoOpcion.incorrecta;
    return EstadoOpcion.normal;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.examen.titulo),
        actions: [
          if (widget.onReportar case final reportar?)
            IconButton(
              tooltip: 'Reportar esta pregunta',
              onPressed: () async {
                final preguntas = await _preguntas;
                if (!context.mounted || _indice >= preguntas.length) return;
                reportar(context, widget.examen, preguntas[_indice]);
              },
              icon: const Icon(Icons.outlined_flag),
            ),
        ],
      ),
      body: FutureBuilder<List<PreguntaExamen>>(
        future: _preguntas,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CargaPuma.compacta());
          }
          if (snapshot.hasError) {
            return _Mensaje(
              texto: 'No se pudieron cargar las preguntas.',
              boton: 'Reintentar',
              alPresionar: () => setState(() {
                _preguntas = widget.repositorio.preguntas(widget.examen.id);
              }),
            );
          }

          final preguntas = snapshot.data!;
          if (preguntas.isEmpty) {
            return const _Mensaje(texto: 'Este examen no tiene preguntas.');
          }
          if (_terminado) {
            return EntradaDifuminada(
              child: _Mensaje(
                texto: 'Acertaste $_aciertos de ${preguntas.length}.',
                boton: 'Volver a exámenes',
                alPresionar: () => Navigator.of(context).pop(),
              ),
            );
          }

          return _vistaPregunta(preguntas);
        },
      ),
    );
  }

  Widget _vistaPregunta(List<PreguntaExamen> preguntas) {
    final pregunta = preguntas[_indice];
    final revision = _revision;

    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: (_indice + 1) / preguntas.length),
          duration: sinAnimaciones(context)
              ? Duration.zero
              : const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, avance, _) => LinearProgressIndicator(
            value: avance,
            minHeight: 3,
            color: ColoresApp.acento,
          ),
        ),
        Expanded(
          // Con la clave, cada pregunta nueva entra con su animación.
          child: ListView(
            key: ValueKey(pregunta.id),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              EntradaDifuminada(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_indice + 1} de ${preguntas.length} · '
                      '${pregunta.seccion}',
                      style: const TextStyle(color: ColoresApp.apagado),
                    ),
                    const SizedBox(height: 12),
                    TextoConLatex(
                      pregunta.enunciado,
                      estilo: const TextStyle(fontSize: 17),
                    ),
                    if (pregunta.imagen case final imagen?)
                      ImagenFigura(imagen),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final (i, opcion) in pregunta.opciones.indexed)
                FilaEntrante(
                  indice: i,
                  child: OpcionExamenTile(
                    letra: String.fromCharCode(65 + i),
                    texto: opcion.texto,
                    estado: _estadoDe(opcion),
                    alPresionar: revision != null || _revisando
                        ? null
                        : () => _responder(pregunta, opcion.id),
                  ),
                ),
              if (_revisando)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CargaPuma.compacta()),
                ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error,
                    style: const TextStyle(color: ColoresApp.naranja),
                  ),
                ),
              // El veredicto y la solución entran juntos, desenfocados.
              if (revision != null)
                EntradaDifuminada(
                  retraso: const Duration(milliseconds: 150),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          IconoVeredicto(
                            correcta: revision.esCorrecta,
                            color: revision.esCorrecta
                                ? ColoresApp.celeste
                                : ColoresApp.naranja,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              revision.esCorrecta
                                  ? '¡Correcto! Es la ${pregunta.letraDe(revision.opcionCorrectaId)}'
                                  : 'La correcta es la ${pregunta.letraDe(revision.opcionCorrectaId)}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: revision.esCorrecta
                                    ? ColoresApp.celeste
                                    : ColoresApp.naranja,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (revision.solucion case final solucion?) ...[
                        const SizedBox(height: 8),
                        TextoConLatex(solucion),
                      ],
                      if (revision.imagenSolucion case final imagen?)
                        ImagenFigura(imagen),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (revision != null)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _siguiente(preguntas.length),
                  child: Text(
                    _indice + 1 >= preguntas.length
                        ? 'Ver resultado'
                        : 'Siguiente pregunta',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Mensaje extends StatelessWidget {
  final String texto;
  final String? boton;
  final VoidCallback? alPresionar;

  const _Mensaje({required this.texto, this.boton, this.alPresionar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
            if (boton != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: alPresionar, child: Text(boton!)),
            ],
          ],
        ),
      ),
    );
  }
}
