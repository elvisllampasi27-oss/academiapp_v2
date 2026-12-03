/// Orden de las pestañas del estudiante en la barra. Se usa en vez de
/// números sueltos (`_pestana.value = 4`): si una pestaña cambia de lugar
/// (Perfil pasará a ser el scroll de Aportes), basta con tocar aquí.
enum PestanaEstudiante {
  inicio('Inicio'),
  cursos('Cursos'),
  examenes('Exámenes'),
  progreso('Progreso'),
  perfil('Perfil');

  /// Lo que dice la barra.
  final String etiqueta;

  const PestanaEstudiante(this.etiqueta);
}
