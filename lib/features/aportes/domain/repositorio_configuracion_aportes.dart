import 'configuracion_aportes.dart';

/// Lee los interruptores y límites de Aportes (`config/funciones`).
abstract class RepositorioConfiguracionAportes {
  Future<ConfiguracionAportes> cargar();
}
