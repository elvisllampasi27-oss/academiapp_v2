import 'package:flutter/material.dart';

import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/vidrio_liquido.dart';
import '../domain/aporte.dart';

/// Temas de «Otros»: no son del temario.
const temasOtros = [
  'Repaso general',
  'Ejercicios',
  'Técnicas de estudio',
  'Admisión UNSCH',
];

/// Hoja de abajo para elegir qué ver: tipo, curso y tema, u Otros.
Future<FiltroAportes?> elegirFiltro(
  BuildContext context, {
  required List<Aporte> aportes,
  required FiltroAportes actual,
}) {
  return showModalBottomSheet<FiltroAportes>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => VidrioLiquido(
      radio: const BorderRadius.vertical(top: Radius.circular(24)),
      child: ColoredBox(
        color: const Color(0xB80A0A0A),
        child: HojaFiltro(aportes: aportes, actual: actual),
      ),
    ),
  );
}

class HojaFiltro extends StatefulWidget {
  final List<Aporte> aportes;
  final FiltroAportes actual;

  const HojaFiltro({super.key, required this.aportes, required this.actual});

  @override
  State<HojaFiltro> createState() => _HojaFiltroState();
}

class _HojaFiltroState extends State<HojaFiltro> {
  late TipoAporte? _tipo = widget.actual.tipo;
  late String? _curso = widget.actual.curso;
  late String? _tema = widget.actual.tema;

  void _listo() {
    final filtro = FiltroAportes(tipo: _tipo, curso: _curso, tema: _tema);
    Navigator.of(context).pop(filtro);
  }

  void _elegirCurso(String curso) {
    setState(() {
      final mismo = _curso == curso && _tema == null;
      _curso = mismo ? null : curso;
      _tema = null;
    });
  }

  void _elegirOtros(String tema) {
    setState(() {
      final mismo = _curso == 'Otros' && _tema == tema;
      _curso = mismo ? null : 'Otros';
      _tema = mismo ? null : tema;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cursos = cursosCon(widget.aportes).where((c) => c != 'Otros');
    final curso = _curso;
    final temas = curso == null || curso == 'Otros'
        ? const <String, int>{}
        : temasDe(widget.aportes, curso);
    final alto = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alto),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ColoresApp.bordeFuerte,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('¿Qué quieres ver?', style: _titulo),
                  ),
                  TextButton(onPressed: _listo, child: const Text('Listo')),
                ],
              ),
              const SizedBox(height: 8),
              _Grupo(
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
              const _Seccion('Cursos'),
              _Grupo(
                children: [
                  for (final c in cursos)
                    _Chip(
                      texto: c,
                      elegido: _curso == c,
                      alTocar: () => _elegirCurso(c),
                    ),
                ],
              ),
              const _Seccion('Otros'),
              _Grupo(
                children: [
                  for (final t in temasOtros)
                    _Chip(
                      texto: t,
                      elegido: _curso == 'Otros' && _tema == t,
                      alTocar: () => _elegirOtros(t),
                    ),
                ],
              ),
              if (temas.isNotEmpty) ...[
                _Seccion('Temas de $curso'),
                for (final MapEntry(key: tema, value: n) in temas.entries)
                  _FilaTema(
                    tema: tema,
                    cuantos: n,
                    elegido: _tema == tema,
                    alTocar: () => setState(() {
                      _tema = _tema == tema ? null : tema;
                    }),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _titulo = TextStyle(fontSize: 20, fontWeight: FontWeight.w800);

class _Seccion extends StatelessWidget {
  final String texto;

  const _Seccion(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  final List<Widget> children;

  const _Grupo({required this.children});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: children);
  }
}

/// Píldora que se llena de blanco al elegirla (con una transición corta).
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

class _FilaTema extends StatelessWidget {
  final String tema;
  final int cuantos;
  final bool elegido;
  final VoidCallback alTocar;

  const _FilaTema({
    required this.tema,
    required this.cuantos,
    required this.elegido,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: alTocar,
      selected: elegido,
      title: Text(tema),
      trailing: Text(
        cuantos == 1 ? '1 aporte' : '$cuantos aportes',
        style: const TextStyle(color: ColoresApp.apagado),
      ),
      leading: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: Icon(
          elegido ? Icons.check_circle : Icons.circle_outlined,
          key: ValueKey(elegido),
          color: elegido ? ColoresApp.texto : ColoresApp.tenue,
        ),
      ),
    );
  }
}
