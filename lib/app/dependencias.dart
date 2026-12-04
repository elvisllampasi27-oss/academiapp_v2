import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../features/academic/domain/repositories/repositorio_contenido.dart';
import '../features/academic/domain/repositories/repositorio_preguntas_video.dart';
import '../features/academic/infrastructure/repositories/repositorio_preguntas_video_firestore.dart';
import '../features/academic/domain/entities/curriculo.dart';
import '../features/academic/domain/repositories/repositorio_curriculo.dart';
import '../features/academic/domain/repositories/repositorio_plan_academico.dart';
import '../features/academic/domain/repositories/repositorio_progreso_clase.dart';
import '../features/academic/domain/repositories/repositorio_recurso.dart';
import '../features/academic/domain/repositories/repositorio_version_academica.dart';
import '../features/academic/infrastructure/repositories/repositorio_contenido_firestore.dart';
import '../features/academic/infrastructure/repositories/repositorio_curriculo_firestore.dart';
import '../features/academic/infrastructure/repositories/repositorio_plan_academico_firestore.dart';
import '../features/academic/infrastructure/repositories/repositorio_progreso_clase_firestore.dart';
import '../features/academic/infrastructure/repositories/repositorio_recurso_firestore.dart';
import '../features/academic/infrastructure/repositories/repositorio_version_academica_firestore.dart';
import '../features/assessment/domain/repositories/repositorio_evaluacion.dart';
import '../features/assessment/domain/repositories/servicio_correccion_evaluacion.dart';
import '../features/assessment/infrastructure/repositories/repositorio_evaluacion_firestore.dart';
import '../features/assessment/infrastructure/services/servicio_correccion_cloud_functions.dart';
import '../features/avisos/domain/aviso.dart';
import '../features/avisos/infrastructure/repositorio_avisos_firestore.dart';
import '../features/enrollment/domain/repositories/repositorio_matricula.dart';
import '../features/enrollment/domain/services/servicio_preparacion_cuenta.dart';
import '../features/enrollment/infrastructure/repositories/repositorio_matricula_firestore.dart';
import '../features/enrollment/infrastructure/services/firebase_servicio_preparacion_cuenta.dart';
import '../features/exams/domain/repositories/repositorio_examenes.dart';
import '../features/exams/domain/repositories/servicio_examenes.dart';
import '../features/exams/infrastructure/repositorio_examenes_firestore.dart';
import '../features/exams/infrastructure/servicio_examenes_cloud_functions.dart';
import '../features/identity/domain/repositories/preferencia_avatar.dart';
import '../features/identity/domain/repositories/registro_actividad.dart';
import '../features/identity/domain/repositories/repositorio_usuario.dart';
import '../features/identity/domain/repositories/servicio_autenticacion.dart';
import '../features/identity/domain/repositories/servicio_autenticacion_google.dart';
import '../features/identity/domain/repositories/servicio_eliminacion_cuenta.dart';
import '../features/identity/domain/repositories/servicio_recuperacion_contrasena.dart';
import '../features/identity/infrastructure/repositories/repositorio_usuario_firestore.dart';
import '../features/identity/infrastructure/services/firebase_servicio_autenticacion.dart';
import '../features/identity/infrastructure/services/firebase_servicio_eliminacion_cuenta.dart';
import '../features/reportes/domain/reporte.dart';
import '../features/reportes/infrastructure/repositorio_reportes_firestore.dart';
import '../features/seminars/domain/seminario.dart';
import '../features/premium/domain/compra_play.dart';
import '../features/recordatorios/domain/recordatorios.dart';
import '../features/recordatorios/infrastructure/servicio_recordatorios_locales.dart';
import '../features/premium/domain/repositorio_premium.dart';
import '../features/premium/infrastructure/elegir_foto.dart';
import '../features/premium/infrastructure/repositorio_premium_firestore.dart';
import '../features/premium/infrastructure/servicio_comprobante_storage.dart';
import '../features/premium/infrastructure/tienda_google_play.dart';
import '../features/seminars/infrastructure/repositorio_seminarios_firestore.dart';
import '../features/narrations/domain/narracion.dart';
import '../features/narrations/infrastructure/repositorio_narraciones_firestore.dart';
import '../features/teachers/domain/clase_docente.dart';
import '../features/teachers/domain/en_vivo.dart';
import '../features/teachers/domain/solicitud_docente.dart';
import '../features/teachers/infrastructure/repositorio_clases_docente_firestore.dart';
import '../features/teachers/infrastructure/repositorio_en_vivos_firestore.dart';
import '../features/teachers/infrastructure/temario_vigente_firestore.dart';
import '../features/teachers/infrastructure/repositorio_docentes_firestore.dart';
import '../features/student_model/domain/repositories/repositorio_evidencia.dart';
import '../features/student_model/infrastructure/repositories/repositorio_evidencia_firestore.dart';
import '../features/tutor/domain/repositories/servicio_tutor.dart';
import '../features/tutor/infrastructure/services/servicio_tutor_cloud_functions.dart';
import '../features/aportes/domain/repositorio_aportes.dart';
import '../features/aportes/infrastructure/aportes_de_prueba.dart';
import '../features/aportes/infrastructure/repositorio_aportes_firebase.dart';
import '../features/aportes/domain/repositorio_configuracion_aportes.dart';
import '../features/aportes/domain/subida_aporte.dart';
import '../features/aportes/infrastructure/repositorio_configuracion_aportes_firestore.dart';
import '../features/aportes/infrastructure/repositorio_subida_aportes_firebase.dart';

/// Vista previa del scroll de Aportes con datos de ejemplo:
///   flutter run --dart-define=APORTES_DEMO=true
const _aportesDemo = bool.fromEnvironment('APORTES_DEMO');

/// Composition root de la app del estudiante: el ÚNICO lugar donde se
/// eligen las implementaciones (Firebase). Las pantallas y servicios
/// reciben interfaces, así se prueban con datos falsos.
class Dependencias {
  final ServicioAutenticacion autenticacion;
  final ServicioRecuperacionContrasena recuperacion;
  final ServicioAutenticacionGoogle google;
  final RepositorioUsuario usuarios;
  final RegistroActividad actividad;

  /// Dónde se guarda el avatar elegido (null: solo dura la sesión).
  final PreferenciaAvatar? avatares;

  final RepositorioMatricula matriculas;
  final RepositorioVersionAcademica versiones;
  final RepositorioPlanAcademico planes;

  /// El temario se lee por versión (y se guarda en memoria).
  final RepositorioCurriculo Function(String versionId) curriculoDe;
  final RepositorioContenido contenidos;
  final RepositorioRecurso recursos;
  final RepositorioProgresoClase progresoClases;

  final RepositorioEvaluacion evaluaciones;
  final ServicioCorreccionEvaluacion correccion;
  final RepositorioEvidencia evidencias;
  final ServicioTutor tutor;
  final RepositorioExamenes examenes;
  final ServicioExamenes servicioExamenes;
  final RepositorioSeminarios seminarios;
  final RepositorioNarraciones narraciones;
  final RepositorioDocentes docentes;
  final RepositorioClasesDocente clasesDocentes;
  final RepositorioEnVivos enVivos;

  /// Temario de la versión vigente (para el docente sin matrícula).
  final Future<Curriculo?> Function() temarioVigente;
  final RepositorioPremium premium;
  final RepositorioReportes reportes;
  final RepositorioAvisos avisos;

  /// Foto del comprobante (galería). null si no se puede en este equipo.
  final Future<Uint8List?> Function()? elegirFoto;

  /// Perfil → Eliminar mi cuenta (null: no se muestra el botón).
  final ServicioEliminacionCuenta? eliminacion;

  /// Matrícula automática y prueba gratis (null: se espera al panel).
  final ServicioPreparacionCuenta? preparacion;

  /// Compra de Premium con Google Play (solo en Android; null en la web).
  final ServicioCompraPlay? compraPlay;

  /// Recordatorios en el teléfono (solo en Android; null en la web).
  final ServicioRecordatorios? recordatorios;

  /// Preguntas dentro de la clase (null: la clase sin preguntas).
  final RepositorioPreguntasVideo? preguntasVideo;

  /// El scroll de Aportes (null: la última pestaña sigue siendo Perfil).
  /// Aparece solo si [RepositorioAportes.disponible] lo permite.
  final RepositorioAportes? aportes;

  /// Subir aportes y los interruptores de Aportes (null: sin la zona de
  /// Aportes del docente).
  final RepositorioSubidaAportes? subidaAportes;
  final RepositorioConfiguracionAportes? configuracionAportes;

  const Dependencias({
    required this.autenticacion,
    required this.recuperacion,
    required this.google,
    required this.usuarios,
    required this.actividad,
    required this.matriculas,
    required this.versiones,
    required this.planes,
    required this.curriculoDe,
    required this.contenidos,
    required this.recursos,
    required this.progresoClases,
    required this.evaluaciones,
    required this.correccion,
    required this.evidencias,
    required this.tutor,
    required this.examenes,
    required this.servicioExamenes,
    required this.seminarios,
    required this.narraciones,
    required this.docentes,
    required this.clasesDocentes,
    required this.enVivos,
    required this.temarioVigente,
    required this.premium,
    required this.reportes,
    required this.avisos,
    this.elegirFoto,
    this.eliminacion,
    this.preparacion,
    this.compraPlay,
    this.recordatorios,
    this.preguntasVideo,
    this.avatares,
    this.aportes,
    this.subidaAportes,
    this.configuracionAportes,
  });

  factory Dependencias.firebase() {
    final autenticacion = FirebaseServicioAutenticacion();
    final usuarios = RepositorioUsuarioFirestore();
    RepositorioCurriculo curriculoDe(String versionId) =>
        RepositorioCurriculoFirestore(versionId: versionId);

    return Dependencias(
      autenticacion: autenticacion,
      recuperacion: autenticacion,
      google: autenticacion,
      usuarios: usuarios,
      actividad: usuarios,
      avatares: usuarios,
      matriculas: RepositorioMatriculaFirestore(),
      versiones: RepositorioVersionAcademicaFirestore(),
      planes: RepositorioPlanAcademicoFirestore(),
      curriculoDe: curriculoDe,
      contenidos: RepositorioContenidoFirestore(),
      recursos: RepositorioRecursoFirestore(),
      progresoClases: RepositorioProgresoClaseFirestore(),
      evaluaciones: RepositorioEvaluacionFirestore(),
      correccion: ServicioCorreccionCloudFunctions(),
      evidencias: RepositorioEvidenciaFirestore(),
      tutor: ServicioTutorCloudFunctions(),
      examenes: RepositorioExamenesFirestore(),
      servicioExamenes: ServicioExamenesCloudFunctions(),
      seminarios: RepositorioSeminariosFirestore(),
      narraciones: RepositorioNarracionesFirestore(),
      docentes: RepositorioDocentesFirestore(),
      clasesDocentes: RepositorioClasesDocenteFirestore(),
      enVivos: RepositorioEnVivosFirestore(),
      temarioVigente: () => leerTemarioVigente(curriculoDe: curriculoDe),
      premium: RepositorioPremiumFirestore(
        comprobantes: ServicioComprobanteStorage(),
      ),
      reportes: RepositorioReportesFirestore(),
      avisos: RepositorioAvisosFirestore(),
      elegirFoto: elegirFotoDeGaleria,
      eliminacion: FirebaseServicioEliminacionCuenta(),
      preparacion: FirebaseServicioPreparacionCuenta(),
      // Se crea al abrir la app para escuchar compras a medio terminar.
      compraPlay: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? ServicioCompraPlay(
              tienda: TiendaGooglePlay(),
              verificar: verificarCompraConFirebase(),
            )
          : null,
      recordatorios: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? ServicioRecordatoriosLocales()
          : null,
      preguntasVideo: RepositorioPreguntasVideoFirestore(),
      aportes: _aportesDemo
          ? RepositorioAportesDePrueba()
          : RepositorioAportesFirebase(),
      subidaAportes: RepositorioSubidaAportesFirebase(),
      configuracionAportes: RepositorioConfiguracionAportesFirestore(),
    );
  }
}
