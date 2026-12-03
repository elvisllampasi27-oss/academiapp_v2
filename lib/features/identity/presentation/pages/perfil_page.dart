import 'package:flutter/material.dart';

import '../../../../core/presentation/avatar_constelacion.dart';
import '../../../../core/presentation/colores_app.dart';
import '../../../../core/presentation/ajustes_prueba.dart';
import '../../../../core/presentation/fondo_animado.dart';
import '../../../../core/presentation/fondo_sol.dart';
import '../../domain/entities/usuario_academiapp.dart';
import '../../../../core/presentation/animaciones.dart';
import '../../../student_model/domain/entities/actividad_alumno.dart';
import '../../../student_model/presentation/mapa_actividad.dart';
import '../widgets/aviso_privacidad.dart';

class PerfilPage extends StatelessWidget {
  final UsuarioAcademiApp usuario;
  final VoidCallback onCerrarSesion;
  final VoidCallback? onAbrirPremium;
  final VoidCallback? onReportar;
  final VoidCallback? onMisReportes;

  /// "¿Eres docente?": pedir la cuenta o ver en qué va.
  final VoidCallback? onDocente;

  /// Actividad del alumno en su matrícula (el mapa de cuadritos).
  final ActividadAlumno? actividad;

  /// "Eliminar mi cuenta" (null: no se muestra).
  final VoidCallback? onEliminarCuenta;

  /// Su avatar de constelación y cómo cambiarlo (null: no se cambia).
  final ValueNotifier<AnimalAvatar>? avatar;
  final ValueChanged<AnimalAvatar>? onCambiarAvatar;

  /// Temporal: para probar el fondo y el avatar (null: no se muestra).
  final AjustesPrueba? ajustes;

  const PerfilPage({
    super.key,
    required this.usuario,
    required this.onCerrarSesion,
    this.onAbrirPremium,
    this.onReportar,
    this.onMisReportes,
    this.onDocente,
    this.actividad,
    this.onEliminarCuenta,
    this.avatar,
    this.onCambiarAvatar,
    this.ajustes,
  });

  /// Si todavía no eligió: el cóndor, en su círculo.
  static final _condor = ValueNotifier(AnimalAvatar.condor);
  static final _siempre = ValueNotifier(true);

  ValueNotifier<AnimalAvatar> get _animal => avatar ?? _condor;
  ValueNotifier<bool> get _circulo => ajustes?.avatarConCirculo ?? _siempre;

  Future<void> _elegirAvatar(BuildContext context, AnimalAvatar actual) async {
    final elegido = await showModalBottomSheet<AnimalAvatar>(
      context: context,
      backgroundColor: const Color(0xFF15161B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _ElegirAvatar(actual: actual),
    );
    if (elegido != null && elegido != actual) onCambiarAvatar?.call(elegido);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: enCascada([
          Row(
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([_animal, _circulo]),
                builder: (context, _) {
                  final animal = _animal.value;
                  return Semantics(
                    button: onCambiarAvatar != null,
                    label: 'Avatar: ${animal.nombre}',
                    excludeSemantics: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onCambiarAvatar == null
                          ? null
                          : () => _elegirAvatar(context, animal),
                      child: AvatarEnCirculo(
                        animal: animal,
                        tamano: 64,
                        conCirculo: _circulo.value,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      usuario.nombre,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      usuario.carreraPostulada ?? usuario.correo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ColoresApp.apagado,
                      ),
                    ),
                    if (onCambiarAvatar != null)
                      GestureDetector(
                        onTap: () => _elegirAvatar(
                          context,
                          avatar?.value ?? AnimalAvatar.condor,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Cambiar avatar',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (actividad case final actividad?) ...[
            MapaActividad(actividad: actividad),
            const SizedBox(height: 16),
          ],
          if (onAbrirPremium != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.workspace_premium,
                  color: ColoresApp.ambar,
                ),
                title: const Text('Premium'),
                subtitle: const Text('Tu plan, beneficios y pagos'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onAbrirPremium,
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mail_outline),
              title: const Text('Correo'),
              subtitle: Text(usuario.correo),
            ),
          ),
          if (onReportar != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.outlined_flag),
                title: const Text('Reportar un problema'),
                subtitle: const Text('Algo no funciona o está mal'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onReportar,
              ),
            ),
          if (onMisReportes != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.forum_outlined),
                title: const Text('Mis reportes'),
                subtitle: const Text('Su estado y la respuesta del equipo'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onMisReportes,
              ),
            ),
          if (onDocente != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.school_outlined,
                  color: ColoresApp.celeste,
                ),
                title: const Text('¿Eres docente?'),
                subtitle: const Text('Solicita tu cuenta o envía tus clases'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onDocente,
              ),
            ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.privacy_tip_outlined),
              title: Text('Política de privacidad'),
              subtitle: Text('Qué datos guardamos y para qué'),
              trailing: Icon(Icons.open_in_new),
              onTap: abrirPoliticaPrivacidad,
            ),
          ),
          if (ajustes case final ajustes?) ...[
            const SizedBox(height: 16),
            _PanelPrueba(ajustes: ajustes),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onCerrarSesion,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
              style: TextButton.styleFrom(foregroundColor: ColoresApp.apagado),
            ),
          ),
          if (onEliminarCuenta != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onEliminarCuenta,
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Eliminar mi cuenta'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade300,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Elegir el animal del avatar: los cinco, vivos, en una grilla.
class _ElegirAvatar extends StatelessWidget {
  final AnimalAvatar actual;

  const _ElegirAvatar({required this.actual});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Elige tu avatar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final animal in AnimalAvatar.values)
                  _OpcionAvatar(
                    animal: animal,
                    elegido: animal == actual,
                    alPresionar: () => Navigator.of(context).pop(animal),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OpcionAvatar extends StatelessWidget {
  final AnimalAvatar animal;
  final bool elegido;
  final VoidCallback alPresionar;

  const _OpcionAvatar({
    required this.animal,
    required this.elegido,
    required this.alPresionar,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: elegido,
      label: animal.nombre,
      excludeSemantics: true,
      child: InkWell(
        onTap: alPresionar,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: elegido
                      ? Colors.white.withValues(alpha: 0.12)
                      : ColoresApp.doradoClaro.withValues(alpha: 0.06),
                  border: Border.all(
                    color: elegido
                        ? Colors.white
                        : ColoresApp.doradoClaro.withValues(alpha: 0.35),
                    width: elegido ? 1.2 : 0.6,
                  ),
                ),
                child: AvatarConstelacion(animal: animal, tamano: 52),
              ),
              const SizedBox(height: 6),
              Text(
                animal.nombre,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: elegido ? Colors.white : const Color(0xFFE4E4E7),
                  fontWeight: elegido ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Temporal: probar el fondo y el avatar en el celular. Cada fila muestra
/// lo elegido para dictarlo luego ("Rayos, 40 %; Líquido, 60 %; sin
/// círculo").
class _PanelPrueba extends StatelessWidget {
  final AjustesPrueba ajustes;

  const _PanelPrueba({required this.ajustes});

  @override
  Widget build(BuildContext context) {
    final a = ajustes;
    return ListenableBuilder(
      listenable: Listenable.merge([a.fondo, a.avatarConCirculo]),
      builder: (context, _) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ColoresApp.borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Probar (temporal)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _Opciones<EstiloSol>(
              titulo: 'Sol',
              opciones: {for (final e in EstiloSol.values) e: e.nombre},
              elegida: a.sol.value,
              alElegir: (e) => a.sol.value = e,
            ),
            _Deslizador(titulo: 'Tamaño del sol', valor: a.tamanoSol),
            _Opciones<AnimacionFondo>(
              titulo: 'Fondo',
              opciones: {for (final e in AnimacionFondo.values) e: e.nombre},
              elegida: a.animacion.value,
              alElegir: (e) => a.animacion.value = e,
            ),
            if (a.animacion.value != AnimacionFondo.ninguna)
              _Deslizador(
                titulo: 'Tamaño del fondo',
                valor: a.tamanoAnimacion,
                minimo: 0.1,
              ),
            _Opciones<bool>(
              titulo: 'Avatar',
              opciones: const {true: 'Con círculo', false: 'Sin círculo'},
              elegida: a.avatarConCirculo.value,
              alElegir: (e) => a.avatarConCirculo.value = e,
            ),
          ],
        ),
      ),
    );
  }
}

class _Opciones<T> extends StatelessWidget {
  final String titulo;
  final Map<T, String> opciones;
  final T elegida;
  final ValueChanged<T> alElegir;

  const _Opciones({
    required this.titulo,
    required this.opciones,
    required this.elegida,
    required this.alElegir,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              titulo,
              style: const TextStyle(color: ColoresApp.apagado),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final valor in opciones.keys)
                  ChoiceChip(
                    label: Text(opciones[valor]!),
                    selected: valor == elegida,
                    showCheckmark: false,
                    onSelected: (_) => alElegir(valor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Deslizador extends StatelessWidget {
  final String titulo;
  final ValueNotifier<double> valor;
  final double minimo;

  const _Deslizador({
    required this.titulo,
    required this.valor,
    this.minimo = 0.2,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$titulo ${(valor.value * 100).round()} %',
          style: const TextStyle(fontSize: 13, color: ColoresApp.apagado),
        ),
        Expanded(
          child: Slider(
            value: valor.value,
            min: minimo,
            max: 1.0,
            divisions: ((1 - minimo) * 20).round(),
            onChanged: (nuevo) => valor.value = nuevo,
          ),
        ),
      ],
    );
  }
}
