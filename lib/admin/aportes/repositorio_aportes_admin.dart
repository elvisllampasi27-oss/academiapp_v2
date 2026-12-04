import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../features/aportes/domain/configuracion_aportes.dart';
import '../../features/aportes/domain/subida_aporte.dart';
import '../registro_admin.dart';
import 'modelo_aportes_admin.dart';

/// Lo que usa el tablero de Aportes del panel. Las decisiones van por la
/// función decidirAporte (las reglas no dejan escribir aportes desde una
/// app, ni desde el panel); los interruptores se guardan aquí, junto con
/// su entrada en registro_admin.
abstract class RepositorioAportesAdmin {
  /// Cuántos esperan revisión, en vivo (para el menú lateral).
  Stream<int> porRevisar();

  /// Lo que va en el tablero (sin los que se están subiendo o no llegaron).
  Future<List<AporteRevision>> aportes();

  /// Enlaces para abrir el video, el PDF o las fotos de un aporte.
  Future<List<String>> enlaces(String aporteId);

  Future<void> decidir(String aporteId, AccionAporte accion, {String? motivo});

  Future<ConfiguracionAportes> configuracion();

  Future<void> guardarConfiguracion(ConfiguracionAportes config);
}

class RepositorioAportesAdminFirebase implements RepositorioAportesAdmin {
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  final FirebaseFunctions functions;
  final FirebaseStorage storage;

  RepositorioAportesAdminFirebase({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
  }) : db = firestore ?? FirebaseFirestore.instance,
       auth = auth ?? FirebaseAuth.instance,
       functions = functions ?? FirebaseFunctions.instance,
       storage = storage ?? FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _aportes =>
      db.collection('aportes');

  static const _enTablero = ['pendiente', 'aprobada', 'oculta', 'rechazada'];

  @override
  Stream<int> porRevisar() => _aportes
      .where('estado', isEqualTo: EstadoAporte.pendiente.name)
      .snapshots()
      .map((q) => q.size);

  @override
  Future<List<AporteRevision>> aportes() async {
    final q = await _aportes.where('estado', whereIn: _enTablero).get();
    final lista = [for (final d in q.docs) _aporte(d.id, d.data())];
    lista.sort((a, b) => _ms(b).compareTo(_ms(a)));
    return lista;
  }

  static int _ms(AporteRevision a) => a.creadoEn?.millisecondsSinceEpoch ?? 0;

  static AporteRevision _aporte(String id, Map<String, dynamic> m) {
    final creado = m['creadoEn'];
    return AporteRevision.desdeMapa(id, {
      ...m,
      'creadoEn': creado is Timestamp ? creado.toDate() : null,
    });
  }

  @override
  Future<List<String>> enlaces(String aporteId) async {
    final privado = await db.collection('aportes_privado').doc(aporteId).get();
    final rutas = (privado.data()?['rutas'] as List?) ?? const [];
    return Future.wait([
      for (final ruta in rutas) storage.ref(ruta as String).getDownloadURL(),
    ]);
  }

  @override
  Future<void> decidir(
    String aporteId,
    AccionAporte accion, {
    String? motivo,
  }) async {
    try {
      await functions.httpsCallable('decidirAporte').call<Object?>({
        'aporteId': aporteId,
        'accion': accion.name,
        'motivo': ?motivo,
      });
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? e.code);
    }
  }

  @override
  Future<ConfiguracionAportes> configuracion() async {
    final d = await db.collection('config').doc('funciones').get();
    return ConfiguracionAportes.desdeMapa(d.data());
  }

  @override
  Future<void> guardarConfiguracion(ConfiguracionAportes c) async {
    final estado = c.activo ? 'encendido' : 'apagado';
    final quien = c.soloAdmin ? 'solo administradores' : '${c.porcentaje} %';
    final lote = db.batch()
      ..set(
        db.collection('config').doc('funciones'),
        c.aMapa(),
        SetOptions(merge: true),
      )
      ..set(
        db.collection('registro_admin').doc(),
        entradaRegistro(
          auth,
          tipo: 'configuracion',
          descripcion: 'Aportes $estado ($quien)',
        ),
      );
    await lote.commit();
  }
}
