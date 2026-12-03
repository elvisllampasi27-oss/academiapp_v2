import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/configuracion_aportes.dart';
import '../domain/repositorio_configuracion_aportes.dart';

class RepositorioConfiguracionAportesFirestore
    implements RepositorioConfiguracionAportes {
  final FirebaseFirestore db;

  RepositorioConfiguracionAportesFirestore({FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;

  @override
  Future<ConfiguracionAportes> cargar() async {
    final d = await db.collection('config').doc('funciones').get();
    return ConfiguracionAportes.desdeMapa(d.data());
  }
}
