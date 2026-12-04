import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../domain/subida_aporte.dart';
import 'subir_archivo.dart';

/// Pedir y confirmar van por las funciones; los archivos, directo a
/// Storage (las funciones no cargan los bytes del video).
class RepositorioSubidaAportesFirebase implements RepositorioSubidaAportes {
  final FirebaseFunctions functions;
  final FirebaseStorage storage;
  final FirebaseFirestore db;

  RepositorioSubidaAportesFirebase({
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
  }) : functions = functions ?? FirebaseFunctions.instance,
       storage = storage ?? FirebaseStorage.instance,
       db = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<TemaPedido>> temasPedidos() async {
    final q = await db
        .collection('aportes_pedidos')
        .orderBy('pedidos', descending: true)
        .limit(6)
        .get();
    return [
      for (final d in q.docs)
        TemaPedido(
          curso: d.data()['curso'] as String? ?? '',
          tema: d.data()['tema'] as String? ?? '',
          pedidos: (d.data()['pedidos'] as num? ?? 0).toInt(),
        ),
    ];
  }

  Future<Map<String, dynamic>> _llamar(String nombre, Object datos) async {
    try {
      final r = await functions.httpsCallable(nombre).call<Object?>(datos);
      return Map<String, dynamic>.from(r.data! as Map);
    } on FirebaseFunctionsException catch (e) {
      throw ErrorSubida(e.message ?? 'No se pudo completar. Intenta otra vez.');
    }
  }

  @override
  Future<TicketSubida> pedir(PedidoSubida pedido) async {
    final r = await _llamar('pedirSubidaAporte', pedido.aMapa());
    return TicketSubida(
      aporteId: r['aporteId'] as String,
      rutas: [for (final ruta in r['rutas'] as List) ruta as String],
      reintento: r['reintento'] == true,
    );
  }

  @override
  Future<void> subir(
    String ruta,
    ArchivoElegido archivo,
    void Function(double progreso) progreso,
  ) async {
    final tarea = await iniciarSubida(storage.ref(ruta), archivo);
    final escucha = tarea.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) progreso(s.bytesTransferred / s.totalBytes);
    });
    try {
      await tarea;
    } on FirebaseException {
      throw const ErrorSubida('Se cortó la subida. Revisa tu conexión.');
    } finally {
      await escucha.cancel();
    }
  }

  @override
  Future<EstadoAporte> confirmar(String aporteId) async {
    final r = await _llamar('confirmarSubidaAporte', {'aporteId': aporteId});
    return EstadoAporte.desde(r['estado']);
  }

  @override
  Stream<List<MiAporte>> misAportes(String uid) {
    final consulta = db
        .collection('aportes')
        .where('docenteUid', isEqualTo: uid)
        .orderBy('creadoEn', descending: true)
        .limit(50);
    return consulta.snapshots().map(_lista);
  }

  static List<MiAporte> _lista(QuerySnapshot<Map<String, dynamic>> q) {
    return [for (final d in q.docs) _miAporte(d)];
  }

  static MiAporte _miAporte(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final creado = m['creadoEn'];
    return MiAporte.desdeMapa(d.id, {
      ...m,
      'creadoEn': creado is Timestamp ? creado.toDate() : null,
    });
  }
}
