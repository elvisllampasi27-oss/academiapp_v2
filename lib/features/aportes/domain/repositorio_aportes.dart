import 'aporte.dart';

/// Los aportes publicados que ve el alumno en el scroll.
abstract class RepositorioAportes {
  /// Del más reciente al más antiguo.
  Future<List<Aporte>> publicados();
}
