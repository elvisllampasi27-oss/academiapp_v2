/// Enlace válido para una figura: https, o el emulador de Storage en esta
/// computadora (http://localhost) cuando se prueba sin el plan Blaze.
bool esEnlaceImagen(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return false;
  if (uri.scheme == 'https') return true;
  return uri.scheme == 'http' &&
      (uri.host == 'localhost' || uri.host == '127.0.0.1');
}

/// Saca el enlace de lo que pegó la persona y lo deja con https.
///
/// Al compartir desde TikTok (y otras apps) se copia un texto con el enlace
/// en medio ("Mira este video de @ana en TikTok https://vm.tiktok.com/…"),
/// y a veces se escribe sin https ("tiktok.com/@ana") o con http. Devuelve
/// el primer enlace, empezando con https://, o null si no hay ninguno.
String? enlaceHttps(String escrito) {
  final texto = escrito.trim();
  final encontrado = _conEsquema.firstMatch(texto)?.group(0);
  String? resto;
  if (encontrado != null) {
    resto = encontrado.replaceFirst(_esquema, '');
  } else if (_dominio.hasMatch(texto)) {
    // Una sola palabra que parece un dominio ("tiktok.com/@ana").
    resto = texto;
  }
  if (resto == null) return null;
  // Quita los signos que quedan pegados si el enlace estaba en una frase.
  final enlace = 'https://${resto.replaceFirst(_signosAlFinal, '')}';
  final uri = Uri.tryParse(enlace);
  if (uri == null || !uri.host.contains('.')) return null;
  return enlace;
}

final _conEsquema = RegExp(r'https?://\S+', caseSensitive: false);
final _esquema = RegExp('^https?://', caseSensitive: false);
final _dominio = RegExp(r'^[\w-]+(\.[\w-]+)*\.[a-zA-Z]{2,}([/?#]\S*)?$');
final _signosAlFinal = RegExp(r'''[)\].,;:!?'"»”’]+$''');

/// Política de privacidad publicada en Firebase Hosting
/// (hosting/privacidad/index.html). Play Store pide este enlace.
const enlacePoliticaPrivacidad =
    'https://academiapp-v2-7b9ce.web.app/privacidad/';

/// Términos y condiciones (hosting/terminos/index.html).
const enlaceTerminos = 'https://academiapp-v2-7b9ce.web.app/terminos/';

/// La parte de los términos sobre Aportes (para los docentes al subir).
const enlaceReglasAportes = '$enlaceTerminos#aportes';

/// Pago de Premium en la web con Culqi (hosting/premium/). Solo se abre
/// desde la versión web: en Android, Google Play no permite enlazar a otro
/// medio de pago.
const enlacePagoWeb = 'https://academiapp-v2-7b9ce.web.app/premium/';
