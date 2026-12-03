/// Guarda qué animal eligió el estudiante para su avatar.
abstract class PreferenciaAvatar {
  Future<void> guardarAvatar(String uid, String avatar);
}
