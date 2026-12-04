import 'package:flutter/material.dart';

import '../../../../core/presentation/avatar_constelacion.dart';
import '../../../../core/presentation/colores_app.dart';
import '../../../../core/presentation/vidrio_liquido.dart';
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

  /// «Mis guardados» de Aportes (null: no se muestra).
  final VoidCallback? onGuardados;

  /// "¿Eres docente?": pedir la cuenta o ver en qué va.
  final VoidCallback? onDocente;

  /// Actividad del alumno en su matrícula (el mapa de cuadritos).
  final ActividadAlumno? actividad;

  /// "Eliminar mi cuenta" (null: no se muestra).
  final VoidCallback? onEliminarCuenta;

  /// Su avatar de constelación y cómo cambiarlo (null: no se cambia).
  final ValueNotifier<AnimalAvatar>? avatar;
  final ValueChanged<AnimalAvatar>? onCambiarAvatar;

  /// Espacio bajo la lista: 120 deja libre la barra flotante; en el panel
  /// lateral no hay barra encima.
  final double margenInferior;

  const PerfilPage({
    super.key,
    required this.usuario,
    required this.onCerrarSesion,
    this.onAbrirPremium,
    this.onReportar,
    this.onMisReportes,
    this.onGuardados,
    this.onDocente,
    this.actividad,
    this.onEliminarCuenta,
    this.avatar,
    this.onCambiarAvatar,
    this.margenInferior = 120,
  });

  /// Si todavía no eligió: el cóndor.
  static final _condor = ValueNotifier(AnimalAvatar.condor);

  Future<void> _elegirAvatar(BuildContext context, AnimalAvatar actual) async {
    // Ventana de vidrio líquido: se ve el fondo difuminado detrás.
    final elegido = await showModalBottomSheet<AnimalAvatar>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => VidrioLiquido(
        radio: const BorderRadius.vertical(top: Radius.circular(24)),
        child: _ElegirAvatar(actual: actual),
      ),
    );
    if (elegido != null && elegido != actual) onCambiarAvatar?.call(elegido);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 24, 20, margenInferior),
        children: enCascada([
          Row(
            children: [
              ValueListenableBuilder<AnimalAvatar>(
                valueListenable: avatar ?? _condor,
                builder: (context, animal, _) {
                  return Semantics(
                    button: onCambiarAvatar != null,
                    label: 'Avatar: ${animal.nombre}',
                    excludeSemantics: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onCambiarAvatar == null
                          ? null
                          : () => _elegirAvatar(context, animal),
                      // Solo el avatar, sin círculo.
                      child: AvatarEnCirculo(
                        animal: animal,
                        tamano: 64,
                        conCirculo: false,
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
                    // Sin el correo (ya está abajo, en "Correo").
                    if (usuario.carreraPostulada case final carrera?) ...[
                      const SizedBox(height: 4),
                      Text(
                        carrera,
                        style: const TextStyle(
                          fontSize: 13,
                          color: ColoresApp.apagado,
                        ),
                      ),
                    ],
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
                  color: ColoresApp.acento,
                ),
                title: const Text('Premium'),
                subtitle: const Text('Tu plan, beneficios y pagos'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onAbrirPremium,
              ),
            ),
          if (onGuardados != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.bookmark_border,
                  color: ColoresApp.perfil,
                ),
                title: const Text('Mis guardados'),
                subtitle: const Text('Los aportes que guardaste'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onGuardados,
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
              leading: Icon(Icons.gavel_outlined),
              title: Text('Términos y condiciones'),
              subtitle: Text('Las reglas para usar Sinchi'),
              trailing: Icon(Icons.open_in_new),
              onTap: abrirTerminos,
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
