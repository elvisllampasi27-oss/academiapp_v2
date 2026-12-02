import 'package:flutter/material.dart';

import '../../core/presentation/avatar_constelacion.dart';
import '../../core/presentation/chip_icono.dart';
import '../../core/presentation/colores_app.dart';
import '../../core/presentation/formato_fecha.dart';
import '../../features/academic/domain/entities/contexto_dia_estudiante.dart';
import '../../features/academic/domain/entities/curso.dart';
import '../../features/academic/domain/entities/semana_plan.dart';
import '../../features/academic/domain/entities/tema.dart';
import '../../features/adaptive_engine/domain/entities/item_mi_ruta.dart';
import '../../features/adaptive_engine/domain/entities/recomendacion.dart';
import '../../features/enrollment/domain/pausa_plan.dart';
import '../../core/presentation/animaciones.dart';
import '../../core/presentation/texto.dart';

/// Inicio: lo primero que ve el estudiante es SU ruta de hoy
/// y lo que le conviene reforzar.
class InicioPage extends StatelessWidget {
  final String nombre;
  final DateTime hoy;
  final ContextoDiaEstudiante dia;
  final List<ItemMiRuta> ruta;
  final void Function(Tema tema, Curso? curso) onAbrirTema;
  final VoidCallback onVerRuta;
  final VoidCallback onAbrirPerfil;

  /// Avisos del equipo (van arriba de "Hoy").
  final Widget? avisos;

  /// En vivos de los docentes (cuenta regresiva y "Unirme").
  final Widget? enVivos;

  /// Aviso del examen semanal abierto.
  final Widget? examen;

  /// Seminarios (en vivo, próximos y los que le ayudan a reforzar).
  final Widget? seminarios;

  /// Cuántas recomendaciones de "Reforzar" se muestran en el inicio.
  final int maximoRefuerzos;

  /// Día 1 de su plan: si todavía no llega, se dice cuándo empieza.
  final DateTime? inicioPlan;

  /// Pagó con el plan en pausa: el lunes en que retoma.
  final DateTime? retomaEl;

  /// Se acabó su prueba o su Premium: el plan espera en esa semana.
  final PausaPlan? pausa;

  /// Abre Premium (desde el aviso de pausa).
  final VoidCallback? onAbrirPremium;

  /// Su avatar de constelación (arriba a la derecha; abre el perfil).
  final ValueNotifier<AnimalAvatar>? avatar;

  const InicioPage({
    super.key,
    required this.nombre,
    required this.hoy,
    required this.dia,
    required this.ruta,
    required this.onAbrirTema,
    required this.onVerRuta,
    required this.onAbrirPerfil,
    this.avisos,
    this.enVivos,
    this.examen,
    this.seminarios,
    this.maximoRefuerzos = 2,
    this.inicioPlan,
    this.retomaEl,
    this.pausa,
    this.onAbrirPremium,
    this.avatar,
  });

  /// El lunes en que retoma, si todavía no llega.
  DateTime? get _retomaPendiente {
    final r = retomaEl;
    if (r == null) return null;
    final dia = DateTime(r.year, r.month, r.day);
    return dia.isAfter(DateTime(hoy.year, hoy.month, hoy.day)) ? dia : null;
  }

  Tema? _tema(String id) {
    for (final tema in dia.temas) {
      if (tema.id == id) return tema;
    }
    return null;
  }

  Curso? _curso(String? id) {
    for (final curso in dia.cursos) {
      if (curso.id == id) return curso;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final retoma = _retomaPendiente;
    // En pausa o esperando el lunes, el día del calendario no es el suyo.
    final numeroDia = pausa != null || retoma != null ? null : dia.dia?.numero;

    final practicados = {for (final item in ruta) ?item.temaId};

    final refuerzos = ruta
        .where((i) => i.recomendacion.tipo == TipoRecomendacion.reforzar)
        .take(maximoRefuerzos)
        .toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: enCascada([
          // Sin saludo: solo su avatar, que lleva al perfil.
          Align(
            alignment: Alignment.centerRight,
            child: _Avatar(avatar: avatar, alPresionar: onAbrirPerfil),
          ),
          const SizedBox(height: 12),
          ?avisos,
          ?enVivos,
          ?examen,
          if (pausa case final pausa?)
            _TarjetaPausa(pausa: pausa, onAbrirPremium: onAbrirPremium)
          else if (retoma != null)
            _TarjetaRetoma(
              retomaEl: retoma,
              semana: inicioPlan == null
                  ? 0
                  : semanaDelPlan(inicioPlan!, retoma),
            )
          else ...[
            _TarjetaHoy(
              dia: dia,
              numeroDia: numeroDia,
              practicados: practicados,
              curso: _curso,
              onAbrirTema: onAbrirTema,
              empiezaEl: inicioPlan != null && inicioPlan!.isAfter(hoy)
                  ? inicioPlan
                  : null,
            ),
            if (dia.semana case final semana? when semana.temaIds.isNotEmpty)
              _BarraSemana(semana: semana, practicados: practicados, hoy: hoy),
          ],
          const SizedBox(height: 24),
          TituloSeccion(
            icono: ChipIcono.icono(Icons.track_changes, ColoresApp.naranja),
            titulo: 'Para reforzar',
            accion: 'Ver ruta',
            alAccion: onVerRuta,
          ),
          const SizedBox(height: 6),
          if (refuerzos.isEmpty)
            _Panel(
              child: Text(
                ruta.isEmpty
                    ? 'Resuelve las prácticas de tus temas y aquí verás qué te conviene reforzar.'
                    : 'Nada urgente por reforzar. Sigue con tu ruta.',
                style: const TextStyle(color: ColoresApp.apagado),
              ),
            )
          else
            for (final item in refuerzos)
              _TarjetaRefuerzo(
                item: item,
                tema: item.temaId == null ? null : _tema(item.temaId!),
                curso: _curso,
                onAbrirTema: onAbrirTema,
              ),
          if (seminarios case final seminarios?) ...[
            const SizedBox(height: 24),
            seminarios,
          ],
        ]),
      ),
    );
  }
}

/// Su avatar de constelación, en un círculo con borde dorado fino.
class _Avatar extends StatelessWidget {
  final ValueNotifier<AnimalAvatar>? avatar;
  final VoidCallback alPresionar;

  const _Avatar({required this.avatar, required this.alPresionar});

  /// Si todavía no eligió: el cóndor.
  static final _condor = ValueNotifier(AnimalAvatar.condor);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Perfil',
      excludeSemantics: true,
      child: InkWell(
        onTap: alPresionar,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ColoresApp.doradoClaro.withValues(alpha: 0.08),
            border: Border.all(
              color: ColoresApp.doradoClaro.withValues(alpha: 0.5),
              width: 0.6,
            ),
          ),
          child: ValueListenableBuilder<AnimalAvatar>(
            valueListenable: avatar ?? _condor,
            builder: (context, animal, _) =>
                AvatarConstelacion(animal: animal, tamano: 34),
          ),
        ),
      ),
    );
  }
}

/// Título de una sección del inicio: su ícono, el nombre y un enlace.
class TituloSeccion extends StatelessWidget {
  final Widget icono;
  final String titulo;
  final String? accion;
  final VoidCallback? alAccion;

  const TituloSeccion({
    super.key,
    required this.icono,
    required this.titulo,
    this.accion,
    this.alAccion,
  });

  @override
  Widget build(BuildContext context) {
    final accion = this.accion;
    return Row(
      children: [
        icono,
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        if (accion != null)
          TextButton(
            onPressed: alAccion,
            style: TextButton.styleFrom(foregroundColor: ColoresApp.apagado),
            child: Text(accion),
          ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ColoresApp.panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ColoresApp.borde),
      ),
      child: child,
    );
  }
}

/// Cuánto lleva de los temas de la semana, camino a su examen del sábado.
class _BarraSemana extends StatelessWidget {
  final SemanaPlan semana;
  final Set<String> practicados;
  final DateTime hoy;

  const _BarraSemana({
    required this.semana,
    required this.practicados,
    required this.hoy,
  });

  @override
  Widget build(BuildContext context) {
    final total = semana.temaIds.length;
    final hechos = semana.temaIds.where(practicados.contains).length;
    final examen = hoy.weekday >= DateTime.saturday
        ? 'examen abierto'
        : 'examen el ${fechaCorta(semana.sabado).toLowerCase()}';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Semana ${semana.numero} · $examen',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '$hechos de $total temas',
                  style: const TextStyle(
                    fontSize: 13,
                    color: ColoresApp.apagado,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            BarraProgreso(valor: total == 0 ? 0 : hechos / total, minHeight: 6),
          ],
        ),
      ),
    );
  }
}

/// Se acabó la prueba o el Premium: el plan espera en su semana.
class _TarjetaPausa extends StatelessWidget {
  final PausaPlan pausa;
  final VoidCallback? onAbrirPremium;

  const _TarjetaPausa({required this.pausa, this.onAbrirPremium});

  @override
  Widget build(BuildContext context) {
    final acabo = pausa.eraPrueba ? 'Tu prueba gratis' : 'Tu Premium';
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.pause_circle_outline, color: ColoresApp.ambar),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tu plan está en pausa en la semana ${pausa.semana}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$acabo terminó el ${fechaCorta(pausa.desde).toLowerCase()}. '
            'Hazte Premium y retomas desde la semana ${pausa.semana}, el '
            'lunes, sin perder lo que avanzaste. Mientras tanto puedes seguir '
            'explorando los cursos.',
            style: const TextStyle(color: ColoresApp.apagado),
          ),
          if (onAbrirPremium case final abrir?) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: abrir, child: const Text('Hazte Premium')),
          ],
        ],
      ),
    );
  }
}

/// Ya pagó: retoma el lunes.
class _TarjetaRetoma extends StatelessWidget {
  final DateTime retomaEl;
  final int semana;

  const _TarjetaRetoma({required this.retomaEl, required this.semana});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Retomas el ${fechaCorta(retomaEl).toLowerCase()}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            semana > 0
                ? 'Ese día sigues con la semana $semana de tu plan. Mientras '
                      'tanto, puedes repasar y explorar los cursos.'
                : 'Mientras tanto, puedes repasar y explorar los cursos.',
            style: const TextStyle(color: ColoresApp.apagado),
          ),
        ],
      ),
    );
  }
}

class _TarjetaHoy extends StatelessWidget {
  final ContextoDiaEstudiante dia;

  /// Su día académico (null en pausa o antes de retomar).
  final int? numeroDia;
  final Set<String> practicados;
  final Curso? Function(String? id) curso;
  final void Function(Tema tema, Curso? curso) onAbrirTema;

  /// Su plan todavía no empieza (null si ya empezó).
  final DateTime? empiezaEl;

  const _TarjetaHoy({
    required this.dia,
    this.numeroDia,
    required this.practicados,
    required this.curso,
    required this.onAbrirTema,
    this.empiezaEl,
  });

  @override
  Widget build(BuildContext context) {
    if (empiezaEl case final inicio? when dia.dia == null) {
      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Empiezas el ${fechaCorta(inicio).toLowerCase()}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ese día verás aquí los temas que te tocan. Mientras tanto, '
              'puedes explorar los cursos.',
              style: TextStyle(color: ColoresApp.apagado),
            ),
          ],
        ),
      );
    }
    if (dia.dia == null) {
      return const _Panel(
        child: Text(
          'Hoy no tienes temas. Aprovecha para descansar o repasar.',
          style: TextStyle(color: ColoresApp.apagado),
        ),
      );
    }

    final temas = [
      for (final actividad in dia.actividades)
        for (final tema in dia.temas)
          if (tema.id == actividad.temaId) tema,
    ];

    final numero = numeroDia;
    final titulo = Row(
      children: [
        ChipIcono.icono(Icons.calendar_today_outlined, ColoresApp.inicio),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Tu ruta de hoy',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        if (numero != null)
          Text(
            'Día $numero',
            style: const TextStyle(fontSize: 12.5, color: ColoresApp.inicio),
          ),
      ],
    );

    if (temas.isEmpty) {
      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            titulo,
            const SizedBox(height: 10),
            const Text(
              'Los temas de hoy todavía no han sido publicados.',
              style: TextStyle(color: ColoresApp.apagado),
            ),
          ],
        ),
      );
    }

    final hechos = temas.where((t) => practicados.contains(t.id)).length;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titulo,
          const SizedBox(height: 10),
          Text(
            '$hechos de ${temas.length} temas',
            style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
          ),
          const SizedBox(height: 8),
          BarraProgreso(
            valor: hechos / temas.length,
            minHeight: 6,
            color: ColoresApp.inicio,
          ),
          const SizedBox(height: 8),
          for (final (i, tema) in temas.indexed)
            FilaEntrante(
              indice: i,
              child: _FilaTema(
                numero: i + 1,
                tema: tema,
                curso: curso(tema.cursoId),
                practicado: practicados.contains(tema.id),
                onAbrirTema: onAbrirTema,
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaTema extends StatelessWidget {
  final int numero;
  final Tema tema;
  final Curso? curso;
  final bool practicado;
  final void Function(Tema tema, Curso? curso) onAbrirTema;

  const _FilaTema({
    required this.numero,
    required this.tema,
    required this.curso,
    required this.practicado,
    required this.onAbrirTema,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onAbrirTema(tema, curso),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: practicado ? const Color(0x1FFFFFFF) : null,
                borderRadius: BorderRadius.circular(12),
                border: practicado
                    ? null
                    : Border.all(color: ColoresApp.ambar, width: 1.5),
              ),
              child: practicado
                  ? const Icon(Icons.check, size: 18)
                  : Text(
                      '$numero',
                      style: const TextStyle(
                        color: ColoresApp.ambar,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tema.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${curso?.nombre ?? ''} · ${practicado ? 'practicado' : 'pendiente'}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: ColoresApp.apagado,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: ColoresApp.tenue),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRefuerzo extends StatelessWidget {
  final ItemMiRuta item;
  final Tema? tema;
  final Curso? Function(String? id) curso;
  final void Function(Tema tema, Curso? curso) onAbrirTema;

  const _TarjetaRefuerzo({
    required this.item,
    required this.tema,
    required this.curso,
    required this.onAbrirTema,
  });

  @override
  Widget build(BuildContext context) {
    final temaActual = tema;
    final cursoActual = curso(temaActual?.cursoId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: temaActual == null
            ? null
            : () => onAbrirTema(temaActual, cursoActual),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ColoresApp.panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ColoresApp.borde),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cursoActual != null) ...[
                ChipIcono(
                  color: ColoresApp.naranja,
                  tamano: 42,
                  child: Text(
                    siglas(cursoActual.nombre),
                    style: const TextStyle(
                      color: ColoresApp.naranja,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(child: _detalleRefuerzo(temaActual, cursoActual)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detalleRefuerzo(Tema? temaActual, Curso? cursoActual) {
    final porcentaje = (item.estado.valor * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'REFORZAR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: ColoresApp.naranja,
                ),
              ),
            ),
            Text(
              'Dominio $porcentaje %',
              style: const TextStyle(fontSize: 12, color: ColoresApp.apagado),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          temaActual?.titulo ?? item.estado.habilidadId,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          '${cursoActual?.nombre ?? ''} · ${item.cantidadEvidencias} respuestas',
          style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
        ),
        const SizedBox(height: 10),
        BarraProgreso(
          valor: item.estado.valor,
          minHeight: 5,
          color: ColoresApp.naranja,
        ),
      ],
    );
  }
}
