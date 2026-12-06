import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/errors/excepcion_autenticacion.dart';
import 'codigos_error_firebase_auth.dart';

/// Cliente web de OAuth del proyecto sinchi-165c8 (no es secreto: también
/// está en android/app/google-services.json). Android lo usa para pedir el
/// idToken que Firebase acepta.
const idClienteWebGoogle =
    '226286582561-enveu2p7q96de0msnv1dk3fptrvj0u08.apps.googleusercontent.com';

Future<void>? _inicio;

/// Elige la cuenta de Google con la hoja nativa de Android (Credential
/// Manager), sin abrir el navegador, y devuelve la credencial para Firebase.
///
/// Antes se usaba signInWithProvider, que abre Chrome: en varios celulares
/// (Xiaomi, por ejemplo) Chrome no vuelve solo a la app después de elegir la
/// cuenta y el alumno tenía que pulsar «atrás».
Future<AuthCredential> credencialGoogleNativa() async {
  final google = GoogleSignIn.instance;
  _inicio ??= google.initialize(serverClientId: idClienteWebGoogle);
  await _inicio;
  try {
    final cuenta = await google.authenticate();
    final idToken = cuenta.authentication.idToken;
    if (idToken == null) {
      throw const ExcepcionAutenticacion(
        TipoErrorAutenticacion.desconocido,
        detalle: 'sin-id-token',
      );
    }
    return GoogleAuthProvider.credential(idToken: idToken);
  } on GoogleSignInException catch (error) {
    throw ExcepcionAutenticacion(
      traducirCodigoGoogleNativo(error.code.name),
      detalle: error.code.name,
    );
  }
}
