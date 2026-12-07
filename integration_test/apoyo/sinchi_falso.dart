import 'dart:typed_data';

import 'package:academiapp_v2/app/dependencias.dart';
import 'package:academiapp_v2/features/academic/domain/entities/area.dart';
import 'package:academiapp_v2/features/academic/domain/entities/contenido.dart';
import 'package:academiapp_v2/features/academic/domain/entities/curriculo.dart';
import 'package:academiapp_v2/features/academic/domain/entities/curso.dart';
import 'package:academiapp_v2/features/academic/domain/entities/plan_academico.dart';
import 'package:academiapp_v2/features/academic/domain/entities/publicacion_tema.dart';
import 'package:academiapp_v2/features/academic/domain/entities/recurso.dart';
import 'package:academiapp_v2/features/academic/domain/entities/tema.dart';
import 'package:academiapp_v2/features/academic/domain/entities/version_academica.dart';
import 'package:academiapp_v2/features/academic/domain/repositories/repositorio_curriculo.dart';
import 'package:academiapp_v2/features/academic/domain/repositories/repositorio_curso.dart';
import 'package:academiapp_v2/features/academic/domain/repositories/repositorio_plan_academico.dart';
import 'package:academiapp_v2/features/academic/domain/repositories/repositorio_tema.dart';
import 'package:academiapp_v2/features/academic/domain/repositories/repositorio_version_academica.dart';
import 'package:academiapp_v2/features/assessment/domain/entities/correccion_intento.dart';
import 'package:academiapp_v2/features/assessment/domain/entities/evaluacion.dart';
import 'package:academiapp_v2/features/assessment/domain/entities/pregunta_presentada.dart';
import 'package:academiapp_v2/features/assessment/domain/repositories/repositorio_evaluacion.dart';
import 'package:academiapp_v2/features/avisos/domain/aviso.dart';
import 'package:academiapp_v2/features/enrollment/domain/entities/matricula.dart';
import 'package:academiapp_v2/features/enrollment/domain/repositories/repositorio_matricula.dart';
import 'package:academiapp_v2/features/enrollment/domain/services/servicio_preparacion_cuenta.dart';
import 'package:academiapp_v2/features/exams/domain/entities/simulacro.dart';
import 'package:academiapp_v2/features/identity/domain/entities/usuario_academiapp.dart';
import 'package:academiapp_v2/features/identity/domain/entities/usuario_autenticado.dart';
import 'package:academiapp_v2/features/identity/domain/repositories/registro_actividad.dart';
import 'package:academiapp_v2/features/narrations/domain/narracion.dart';
import 'package:academiapp_v2/features/premium/domain/configuracion_academia.dart';
import 'package:academiapp_v2/features/premium/domain/cupon.dart';
import 'package:academiapp_v2/features/premium/domain/pago.dart';
import 'package:academiapp_v2/features/premium/domain/repositorio_premium.dart';
import 'package:academiapp_v2/features/reportes/domain/reporte.dart';
import 'package:academiapp_v2/features/seminars/domain/seminario.dart';
import 'package:academiapp_v2/features/student_model/domain/entities/evidencia.dart';
import 'package:academiapp_v2/features/teachers/domain/clase_docente.dart';
import 'package:academiapp_v2/features/teachers/domain/en_vivo.dart';
import 'package:academiapp_v2/features/teachers/domain/solicitud_docente.dart';
import 'package:academiapp_v2/features/tutor/domain/entities/mensaje_tutor.dart';
import 'package:academiapp_v2/features/tutor/domain/entities/respuesta_tutor.dart';
import 'package:academiapp_v2/features/tutor/domain/repositories/servicio_tutor.dart';

// Los mismos dobles que usan las pruebas de widgets.
import '../../test/features/academic/fakes_material.dart';
import '../../test/features/adaptive_engine/fakes_mi_ruta.dart';
import '../../test/features/assessment/fakes_practica.dart';
import '../../test/features/exams/fakes_examenes.dart';
import '../../test/features/identity/fakes_identidad.dart';

/// Desde dónde empieza cada flujo de punta a punta.
enum Escenario {
  /// Sin sesión ni matrícula: se registra y la matrícula la crea el
  /// servidor (falso) al preparar su cuenta.
  nuevo,

  /// Ana, con sesión y su plan andando desde el lunes de esta semana.
  conPlan,

  /// Ana, con sesión; su prueba gratis terminó hace 7 días.
  enPausa,
}

const versionE2E = 'version-e2e';
const temaPractica = 'algebra-02';
const habilidadPractica = 'algebra-02-general';

/// Sinchi entero, sin Firebase: un [Dependencias] con todas sus piezas en
/// memoria. Las fechas se arman respecto a hoy para que los flujos pasen
/// cualquier día (la app usa la fecha real).
class SinchiFalso {
  final Escenario escenario;
  final DateTime hoy;

  SinchiFalso(this.escenario, {DateTime? hoy}) : hoy = hoy ?? DateTime.now() {
    if (escenario == Escenario.conPlan) {
      _conSesion();
      _matricular('uid-ana', inicio: lunes);
      premium.darPrueba('uid-ana', hasta: _mas(lunes, 14));
    } else if (escenario == Escenario.enPausa) {
      _conSesion();
      _matricular('uid-ana', inicio: _mas(lunes, -21));
      premium.darPrueba('uid-ana', hasta: _mas(lunes, -7));
    }
  }

  /// El lunes de esta semana, a las 00:00.
  DateTime get lunes =>
      DateTime(hoy.year, hoy.month, hoy.day - hoy.weekday + 1);

  static DateTime _mas(DateTime dia, int dias) =>
      DateTime(dia.year, dia.month, dia.day + dias);

  final auth = AuthFalsoConfigurable();
  final usuarios = RepositorioUsuarioEnMemoria();
  final matriculas = MatriculasEnMemoria();
  final premium = PremiumEnMemoria();

  /// Lo que el servidor guarda al corregir: la entrada del BKT.
  final evidencias = <Evidencia>[];
  late final correccion = CorreccionQueGuardaEvidencias(this);
  late final examenes = ExamenesSemanalesFalsos(hoy);

  void _conSesion() {
    auth.usuarioActual = const UsuarioAutenticado(
      uid: 'uid-ana',
      correo: 'ana@sinchi.pe',
      nombre: 'Ana Quispe',
    );
    usuarios.usuarios['uid-ana'] = UsuarioAcademiApp(
      uid: 'uid-ana',
      correo: 'ana@sinchi.pe',
      nombre: 'Ana Quispe',
      rol: RolUsuario.estudiante,
      estado: EstadoUsuario.activo,
      fechaCreacion: _mas(lunes, -30),
      carreraPostulada: 'Derecho',
    );
  }

  void _matricular(String uid, {required DateTime inicio}) {
    matriculas.porUsuario[uid] = Matricula(
      id: 'matricula-$uid',
      usuarioId: uid,
      versionId: versionE2E,
      fechaMatricula: inicio,
      fechaInicioAcademico: inicio,
      estado: EstadoMatricula.activa,
    );
  }

  /// `prepararCuenta` del servidor: matrícula con prueba gratis.
  late final preparacion = PreparacionFalsa(() {
    final uid = auth.usuarioActual!.uid;
    _matricular(uid, inicio: lunes);
    final pruebaHasta = _mas(lunes, 14);
    premium.darPrueba(uid, hasta: pruebaHasta);
    return PlanPreparado(
      nuevo: true,
      versionNombre: 'Ciclo E2E',
      inicio: lunes,
      pruebaHasta: pruebaHasta,
    );
  });

  Dependencias dependencias() {
    final curriculo = CurriculoEnMemoria(curriculoE2E);
    return Dependencias(
      autenticacion: auth,
      recuperacion: auth,
      google: auth,
      usuarios: usuarios,
      actividad: const ActividadQueNoGuarda(),
      matriculas: matriculas,
      versiones: VersionesEnMemoria(
        VersionAcademica(
          id: versionE2E,
          codigo: 'E2E',
          nombre: 'Ciclo E2E',
          fechaApertura: _mas(lunes, -60),
          estado: EstadoVersionAcademica.activa,
        ),
      ),
      planes: const PlanesEnMemoria(),
      curriculoDe: (_) => curriculo,
      contenidos: RepositorioContenidoEnMemoria(const [
        Contenido(
          id: 'contenido-1',
          temaId: temaPractica,
          nombre: 'Grado de un polinomio',
          orden: 1,
        ),
      ]),
      recursos: RepositorioRecursoEnMemoria([
        recurso(
          'ejercicios-polinomios',
          tipo: TipoRecurso.ejercicio,
          titulo: 'Ejercicios de polinomios',
          temaId: temaPractica,
          versionId: versionE2E,
          ubicacion: 'https://ejemplo.pe/polinomios.pdf',
        ),
      ]),
      progresoClases: RepositorioProgresoClaseEnMemoria(),
      evaluaciones: const EvaluacionesEnMemoria(),
      correccion: correccion,
      evidencias: RepositorioEvidenciaEnMemoria(evidencias, const {
        habilidadPractica: temaPractica,
      }),
      tutor: const TutorFalso(),
      examenes: RepositorioExamenesEnMemoria(),
      servicioExamenes: examenes,
      seminarios: const SeminariosVacios(),
      narraciones: const NarracionesVacias(),
      docentes: const DocentesVacios(),
      clasesDocentes: const ClasesDocenteVacias(),
      enVivos: const EnVivosVacios(),
      temarioVigente: () async => curriculoE2E,
      premium: premium,
      reportes: const ReportesQueNoGuardan(),
      avisos: const AvisosVacios(),
      preparacion: preparacion,
    );
  }
}

/// 2 áreas, 3 cursos y 6 temas, todos publicados.
const curriculoE2E = Curriculo(
  versionId: versionE2E,
  areas: [
    Area(id: 'matematica', nombre: 'Matemática', orden: 1),
    Area(id: 'comunicacion', nombre: 'Comunicación', orden: 2),
  ],
  cursos: [
    Curso(
      id: 'aritmetica',
      areaId: 'matematica',
      nombre: 'Aritmética',
      orden: 1,
    ),
    Curso(id: 'algebra', areaId: 'matematica', nombre: 'Álgebra', orden: 2),
    Curso(id: 'lenguaje', areaId: 'comunicacion', nombre: 'Lenguaje', orden: 3),
  ],
  temas: [
    Tema(
      id: 'aritmetica-01',
      cursoId: 'aritmetica',
      titulo: 'Números naturales',
      orden: 1,
    ),
    Tema(
      id: 'aritmetica-02',
      cursoId: 'aritmetica',
      titulo: 'Fracciones',
      orden: 2,
    ),
    Tema(id: 'algebra-01', cursoId: 'algebra', titulo: 'Exponentes', orden: 1),
    Tema(id: temaPractica, cursoId: 'algebra', titulo: 'Polinomios', orden: 2),
    Tema(
      id: 'lenguaje-01',
      cursoId: 'lenguaje',
      titulo: 'El signo lingüístico',
      orden: 1,
    ),
    Tema(
      id: 'lenguaje-02',
      cursoId: 'lenguaje',
      titulo: 'Ortografía',
      orden: 2,
    ),
  ],
);

class MatriculasEnMemoria implements RepositorioMatricula {
  final Map<String, Matricula> porUsuario = {};

  @override
  Future<Matricula?> buscarActivaPorUsuarioId(String usuarioId) async =>
      porUsuario[usuarioId];
}

class VersionesEnMemoria implements RepositorioVersionAcademica {
  final VersionAcademica version;

  VersionesEnMemoria(this.version);

  @override
  Future<VersionAcademica?> buscarPorId(String versionId) async =>
      versionId == version.id ? version : null;
}

class PlanesEnMemoria implements RepositorioPlanAcademico {
  const PlanesEnMemoria();

  @override
  Future<PlanAcademico?> buscarActivoPorVersionId(String versionId) async =>
      PlanAcademico(id: 'plan-e2e', versionId: versionId, nombre: 'Plan E2E');
}

class CurriculoEnMemoria implements RepositorioCurriculo {
  final Curriculo curriculo;

  CurriculoEnMemoria(this.curriculo);

  @override
  Future<Curriculo> obtener() async => curriculo;

  @override
  Future<Set<String>> temasPublicados() async => {
    for (final tema in curriculo.temas) tema.id,
  };

  @override
  Future<List<PublicacionTema>> obtenerPublicadasPorVersionId(
    String versionId,
  ) async => [
    for (final tema in curriculo.temas)
      PublicacionTema(
        id: '${versionId}__${tema.id}',
        versionId: versionId,
        temaId: tema.id,
        publicada: true,
      ),
  ];

  @override
  RepositorioCurso get cursos => CursosEnMemoria(curriculo.cursos);

  @override
  RepositorioTema get temas => TemasEnMemoria(curriculo.temas);
}

class CursosEnMemoria implements RepositorioCurso {
  final List<Curso> lista;

  CursosEnMemoria(this.lista);

  @override
  Future<List<Curso>> obtenerActivos() async => lista;
}

class TemasEnMemoria implements RepositorioTema {
  final List<Tema> lista;

  TemasEnMemoria(this.lista);

  @override
  Future<List<Tema>> obtenerActivos() async => lista;
}

/// Un quiz de 2 preguntas en «Polinomios»; la correcta siempre es la «b».
class EvaluacionesEnMemoria implements RepositorioEvaluacion {
  const EvaluacionesEnMemoria();

  @override
  Future<List<Evaluacion>> obtenerPublicadasPorTema({
    required String temaId,
    required String versionId,
  }) async => [
    if (temaId == temaPractica)
      Evaluacion(
        id: 'quiz-polinomios',
        temaId: temaId,
        versionId: versionId,
        tipo: TipoEvaluacion.practica,
        estado: EstadoEvaluacion.publicada,
        nivel: 'basica',
      ),
  ];

  @override
  Future<List<PreguntaPresentada>> obtenerPreguntas(
    String evaluacionId,
  ) async => [
    pregunta('p1', 1, '¿Cuál es el grado de 3x² + 2x − 5?'),
    pregunta('p2', 2, '¿Cuántos términos tiene x³ − x?'),
  ];
}

/// El servidor falso corrige como `enviarIntentoEvaluacion` y deja las
/// evidencias que después lee el BKT.
class CorreccionQueGuardaEvidencias extends CorreccionFalsa {
  final SinchiFalso sinchi;

  CorreccionQueGuardaEvidencias(this.sinchi) : super({'p1': 'b', 'p2': 'b'});

  @override
  Future<CorreccionIntento> enviar({
    required String intentoId,
    required String evaluacionId,
    required Map<String, String> respuestas,
    required Map<String, int> tiemposMs,
  }) async {
    final correccion = await super.enviar(
      intentoId: intentoId,
      evaluacionId: evaluacionId,
      respuestas: respuestas,
      tiemposMs: tiemposMs,
    );
    final uid = sinchi.auth.usuarioActual!.uid;
    for (final (i, detalle) in correccion.detalle.indexed) {
      sinchi.evidencias.add(
        Evidencia(
          id: '$intentoId-$i',
          matriculaId: 'matricula-$uid',
          respuestaId: '$intentoId-${detalle.preguntaId}',
          habilidadId: habilidadPractica,
          origen: OrigenEvidencia.practica,
          resultado: detalle.esCorrecta
              ? ResultadoEvidencia.correcta
              : ResultadoEvidencia.incorrecta,
          dificultad: DificultadEvidencia.basica,
          numeroIntento: 1,
          ayudaUtilizada: false,
          fecha: DateTime.now(),
        ),
      );
    }
    return correccion;
  }
}

/// El examen de la semana 1 abierto; al enviarlo, Ana queda primera.
class ExamenesSemanalesFalsos extends ServicioExamenesFalso {
  final DateTime hoy;
  int envios = 0;

  ExamenesSemanalesFalsos(this.hoy)
    : super(
        preguntasSimulacro: [
          preguntaExamen('e1'),
          preguntaExamen('e2', seccion: 'Comunicación'),
        ],
      ) {
    estado = EstadoExamenSemanal(
      semana: 1,
      titulo: 'Semana 1 · Ciclo E2E',
      publicado: true,
      totalPreguntas: 2,
      cierra: DateTime(hoy.year, hoy.month, hoy.day + 3),
    );
  }

  @override
  Future<Simulacro> iniciarSimulacro() async => Simulacro(
    id: 'simulacro-e2e',
    titulo: 'Semana 1 · Ciclo E2E',
    duracionSegundos: 2400,
    vence: DateTime.now().add(const Duration(minutes: 40)),
    preguntas: preguntasSimulacro,
  );

  @override
  Future<ResultadoSimulacro> enviarSimulacro({
    required String simulacroId,
    required Map<String, String> respuestas,
  }) async {
    envios++;
    final resultado = await super.enviarSimulacro(
      simulacroId: simulacroId,
      respuestas: respuestas,
    );
    final ana = PuestoRanking(
      puesto: 1,
      nombre: 'Ana Q.',
      puntaje: resultado.puntaje,
      correctas: resultado.correctas,
      total: resultado.total,
      tiempoUsadoSegundos: resultado.tiempoUsadoSegundos,
      soyYo: true,
    );
    rankingSemanal = RankingSemanal(
      titulo: 'Semana 1 · Ciclo E2E',
      participantes: 12,
      top: [ana],
      yo: ana,
    );
    estado = EstadoExamenSemanal(
      semana: 1,
      titulo: 'Semana 1 · Ciclo E2E',
      publicado: true,
      totalPreguntas: 2,
      intento: EstadoIntento.completado,
      puntaje: resultado.puntaje,
    );
    return resultado;
  }
}

class PremiumEnMemoria implements RepositorioPremium {
  /// Con llave pública: en la web se paga con Culqi.
  static const configuracion = ConfiguracionAcademia(
    culqiLlavePublica: 'pk_test_e2e',
  );

  final Map<String, DateTime> _pruebaHasta = {};
  int pagosEnviados = 0;

  void darPrueba(String uid, {required DateTime hasta}) =>
      _pruebaHasta[uid] = hasta;

  @override
  Future<EstadoPremium> cargar(String uid) async => EstadoPremium(
    configuracion: configuracion,
    premiumHasta: _pruebaHasta[uid],
    pruebaHasta: _pruebaHasta[uid],
    pagos: const [],
  );

  @override
  Future<Cupon?> cupon(String codigo, DateTime ahora) async => null;

  @override
  Future<void> enviarPago({
    required String uid,
    required String nombre,
    required String correo,
    required MetodoPago metodo,
    required String operacion,
    required int monto,
    String? cupon,
    Uint8List? foto,
  }) async {
    pagosEnviados++;
  }
}

class PreparacionFalsa implements ServicioPreparacionCuenta {
  final PlanPreparado Function() alPreparar;
  int llamadas = 0;

  PreparacionFalsa(this.alPreparar);

  @override
  Future<PlanPreparado> preparar() async {
    llamadas++;
    return alPreparar();
  }
}

class ActividadQueNoGuarda implements RegistroActividad {
  const ActividadQueNoGuarda();

  @override
  Future<void> registrar(String uid) async {}
}

class TutorFalso implements ServicioTutor {
  const TutorFalso();

  @override
  Future<RespuestaTutor> preguntar({
    required String versionId,
    required String temaId,
    required String pregunta,
    required List<MensajeTutor> historial,
  }) async => const RespuestaTutor(
    texto: 'El grado es el mayor exponente.',
    restantesHoy: 2,
    limiteDiario: 3,
  );
}

class SeminariosVacios implements RepositorioSeminarios {
  const SeminariosVacios();

  @override
  Future<List<Seminario>> listar() async => const [];
}

class NarracionesVacias implements RepositorioNarraciones {
  const NarracionesVacias();

  @override
  Future<List<Narracion>> delTema({
    required String versionId,
    required String temaId,
  }) async => const [];
}

class DocentesVacios implements RepositorioDocentes {
  const DocentesVacios();

  @override
  Future<SolicitudDocente?> miSolicitud(String uid) async => null;

  @override
  Future<PerfilDocente?> perfil(String uid) async => null;

  @override
  Future<void> solicitar({
    required String uid,
    required String nombre,
    required String correo,
    required String celular,
    required String cursos,
    required List<String> enlaces,
    required String mensaje,
  }) async {}
}

class ClasesDocenteVacias implements RepositorioClasesDocente {
  const ClasesDocenteVacias();

  @override
  Future<List<ClaseDocente>> delTema(String temaId) async => const [];

  @override
  Future<Set<String>> conMiCorazon(String uid, List<String> claseIds) async =>
      const {};

  @override
  Future<void> darCorazon(String claseId, String uid) async {}

  @override
  Future<void> quitarCorazon(String claseId, String uid) async {}

  @override
  Future<List<ClaseDocente>> deDocente(String docenteUid) async => const [];

  @override
  Future<List<ClaseDocente>> mias(String docenteUid) async => const [];

  @override
  Future<void> enviar({
    required String docenteUid,
    required String docenteNombre,
    required String temaId,
    required String temaTitulo,
    required String cursoNombre,
    required String titulo,
    required String videoId,
  }) async {}
}

class EnVivosVacios implements RepositorioEnVivos {
  const EnVivosVacios();

  @override
  Future<List<EnVivo>> vigentes() async => const [];

  @override
  Future<List<EnVivo>> delDocente(String docenteUid) async => const [];

  @override
  Future<List<EnVivo>> mios(String docenteUid) async => const [];

  @override
  Future<void> programar({
    required String docenteUid,
    required String docenteNombre,
    required String titulo,
    required PlataformaEnVivo plataforma,
    required String enlace,
    required DateTime inicio,
    required int duracionMinutos,
    String? cursoNombre,
  }) async {}

  @override
  Future<void> cancelar(EnVivo enVivo) async {}
}

class ReportesQueNoGuardan implements RepositorioReportes {
  const ReportesQueNoGuardan();

  @override
  Future<void> enviar({
    required String uid,
    required String nombre,
    required String correo,
    required TipoReporte tipo,
    required String mensaje,
    required ContextoReporte contexto,
  }) async {}

  @override
  Future<List<Reporte>> mios(String uid) async => const [];
}

class AvisosVacios implements RepositorioAvisos {
  const AvisosVacios();

  @override
  Future<List<Aviso>> activos() async => const [];
}
