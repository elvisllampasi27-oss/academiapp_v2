import 'aporte.dart';

/// Lo que el alumno marca en un aporte.
enum MarcaAporte { meGusta, guardado }

/// Lo que se lee al abrir el scroll: qué ya marcó el alumno y cuántos vio
/// hoy (para el tope diario).
class SesionAportes {
  final Set<String> meGusta;
  final Set<String> guardados;

  /// Docentes que marcó «No me interesa».
  final Set<String> sinInteres;
  final int vistasHoy;
  final int topeDiario;

  const SesionAportes({
    this.meGusta = const {},
    this.guardados = const {},
    this.sinInteres = const {},
    this.vistasHoy = 0,
    this.topeDiario = 40,
  });
}

/// Los aportes publicados que ve el alumno en el scroll.
abstract class RepositorioAportes {
  /// ¿Le toca ver Aportes? (encendido en el panel y dentro del porcentaje).
  Future<bool> disponible();

  Future<SesionAportes> sesion();

  /// Del más reciente al más antiguo; con curso (y tema), solo esos.
  Future<List<Aporte>> publicados({String? curso, String? tema});

  /// Lo que guardó, del más reciente al más antiguo.
  Future<List<Aporte>> guardados();

  /// Enlaces para ver sus archivos (vacío: se muestra la vista de prueba).
  Future<List<String>> archivos(Aporte aporte);

  /// Enlace de la copia con marca de agua (null: aún no está lista).
  Future<String?> descarga(Aporte aporte);

  /// «No me interesa este docente» (false: deshacer).
  Future<void> noMeInteresa(String docenteUid, bool valor);

  /// Pone o quita la marca. Devuelve el contador del aporte.
  Future<int> marcar(String aporteId, MarcaAporte marca, bool valor);

  /// true si es la primera vez que este alumno lo pide.
  Future<bool> pedirTema(String curso, String tema);

  /// Cuántos aportes vio hoy (se guarda para el tope diario).
  Future<void> anotarVistas(int vistasHoy);
}
