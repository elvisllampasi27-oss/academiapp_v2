import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../domain/aporte.dart';
import '../domain/configuracion_aportes.dart';
import '../domain/repositorio_aportes.dart';

/// El scroll de verdad: lo publicado se lee de Firestore y los archivos de
/// Storage; me gusta, guardar y pedir van por las funciones (así nadie
/// infla los contadores).
class RepositorioAportesFirebase implements RepositorioAportes {
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  final FirebaseFunctions functions;
  final FirebaseStorage storage;

  /// Cuántos se leen de una vez.
  static const lote = 50;

  RepositorioAportesFirebase({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
  }) : db = firestore ?? FirebaseFirestore.instance,
       auth = auth ?? FirebaseAuth.instance,
       functions = functions ?? FirebaseFunctions.instance,
       storage = storage ?? FirebaseStorage.instance;

  String get _uid => auth.currentUser?.uid ?? '';

  Future<ConfiguracionAportes> _config() async {
    final d = await db.collection('config').doc('funciones').get();
    return ConfiguracionAportes.desdeMapa(d.data());
  }

  @override
  Future<bool> disponible() async {
    final usuario = auth.currentUser;
    if (usuario == null) return false;
    final config = await _config();
    if (!config.activo) return false;
    final token = await usuario.getIdTokenResult();
    final esAdmin = token.claims?['admin'] == true;
    return config.puedeVer(uid: usuario.uid, esAdmin: esAdmin);
  }

  @override
  Future<SesionAportes> sesion() async {
    final config = _config();
    final marcas = db
        .collection('aportes_marcas')
        .where('uid', isEqualTo: _uid)
        .get();
    final vistas = db.collection('aportes_vistas').doc(_uid).get();
    final ocultos = db.collection('aportes_ocultos').doc(_uid).get();

    final meGusta = <String>{};
    final guardados = <String>{};
    for (final d in (await marcas).docs) {
      final id = d.data()['aporteId'] as String? ?? '';
      if (d.data()['meGusta'] == true) meGusta.add(id);
      if (d.data()['guardado'] == true) guardados.add(id);
    }
    final hoy = (await vistas).data();
    final docentes = (await ocultos).data()?['docentes'] as List? ?? const [];
    return SesionAportes(
      meGusta: meGusta,
      guardados: guardados,
      sinInteres: {for (final d in docentes) '$d'},
      vistasHoy: hoy?['dia'] == diaDeHoy(DateTime.now())
          ? (hoy?['vistas'] as num? ?? 0).toInt()
          : 0,
      topeDiario: (await config).topeVistasDia,
    );
  }

  @override
  Future<List<Aporte>> publicados({String? curso, String? tema}) async {
    var q = db.collection('aportes').where('estado', isEqualTo: 'aprobada');
    if (curso != null) q = q.where('curso', isEqualTo: curso);
    if (curso != null && tema != null) q = q.where('tema', isEqualTo: tema);
    final r = await q.orderBy('aprobadoEn', descending: true).limit(lote).get();
    return [for (final d in r.docs) aporteDesdeMapa(d.id, d.data())];
  }

  @override
  Future<List<Aporte>> guardados() async {
    final r = await db
        .collection('aportes_marcas')
        .where('uid', isEqualTo: _uid)
        .where('guardado', isEqualTo: true)
        .get();
    final marcas = r.docs.map((d) => d.data()).toList()
      ..sort((a, b) => _ms(b['guardadoEn']).compareTo(_ms(a['guardadoEn'])));
    final aportes = await Future.wait([
      for (final m in marcas) _publicado(m['aporteId'] as String? ?? ''),
    ]);
    return [for (final a in aportes) ?a];
  }

  static int _ms(Object? fecha) =>
      fecha is Timestamp ? fecha.millisecondsSinceEpoch : 0;

  /// El aporte si sigue publicado (si lo ocultaron, ya no se muestra).
  Future<Aporte?> _publicado(String id) async {
    if (id.isEmpty) return null;
    try {
      final d = await db.collection('aportes').doc(id).get();
      final datos = d.data();
      if (datos == null || datos['estado'] != 'aprobada') return null;
      return aporteDesdeMapa(d.id, datos);
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<List<String>> archivos(Aporte aporte) => Future.wait([
    for (final ruta in rutasDeAporte(aporte))
      storage.ref(ruta).getDownloadURL(),
  ]);

  @override
  Future<String?> descarga(Aporte aporte) async {
    if (!aporte.descargaLista) return null;
    return storage.ref(rutaDescarga(aporte)).getDownloadURL();
  }

  @override
  Future<void> noMeInteresa(String docenteUid, bool valor) async {
    final cambio = valor
        ? FieldValue.arrayUnion([docenteUid])
        : FieldValue.arrayRemove([docenteUid]);
    final ref = db.collection('aportes_ocultos').doc(_uid);
    await ref.set({'docentes': cambio}, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>> _llamar(String nombre, Object datos) async {
    try {
      final r = await functions.httpsCallable(nombre).call<Object?>(datos);
      return Map<String, dynamic>.from(r.data! as Map);
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'No se pudo. Intenta otra vez.');
    }
  }

  @override
  Future<int> marcar(String aporteId, MarcaAporte marca, bool valor) async {
    final r = await _llamar('marcarAporte', {
      'aporteId': aporteId,
      'cual': marca.name,
      'valor': valor,
    });
    return (r['cuenta'] as num? ?? 0).toInt();
  }

  @override
  Future<bool> pedirTema(String curso, String tema) async {
    final r = await _llamar('pedirTemaAporte', {'curso': curso, 'tema': tema});
    return r['nuevo'] == true;
  }

  @override
  Future<void> anotarVistas(int vistasHoy) async {
    final hoy = {'dia': diaDeHoy(DateTime.now()), 'vistas': vistasHoy};
    await db.collection('aportes_vistas').doc(_uid).set(hoy);
  }
}

/// «2026-12-04»: el día del teléfono, para reiniciar el tope cada día.
String diaDeHoy(DateTime ahora) =>
    '${ahora.year}-${_dos(ahora.month)}-${_dos(ahora.day)}';

String _dos(int n) => n.toString().padLeft(2, '0');
