import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Las opciones de Firebase para arrancar la app o el panel.
///
/// En la web, el inicio con Google se abre en el mismo dominio desde el que
/// se entró (`web.app` o `firebaseapp.com`). Si se abre en el otro, Chrome
/// en Android separa el almacenamiento de los dos dominios y Google se queda
/// en «missing initial state» sin volver a la app.
FirebaseOptions opcionesFirebase() {
  final base = DefaultFirebaseOptions.currentPlatform;
  if (!kIsWeb) return base;
  return opcionesParaDominio(base, Uri.base.host);
}

/// [base] con `authDomain` = [dominio] si es uno de los del hosting del
/// proyecto; si no (por ejemplo `localhost`), [base] tal cual.
FirebaseOptions opcionesParaDominio(FirebaseOptions base, String dominio) {
  final propios = {
    '${base.projectId}.web.app',
    '${base.projectId}.firebaseapp.com',
  };
  if (!propios.contains(dominio)) return base;
  return base.copyWith(authDomain: dominio);
}
