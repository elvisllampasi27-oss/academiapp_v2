# 2. Análisis y diseño del sistema

## 2.1 Diagrama de casos de uso

```mermaid
flowchart LR
  P((Postulante))
  D((Docente))
  A((Administrador))
  G[[Gemini]]
  C[[Culqi / Google Play]]

  subgraph Sinchi
    UC1([Registrarse / iniciar sesión])
    UC2([Ver plan del día])
    UC3([Ver clase del tema])
    UC4([Resolver práctica])
    UC5([Ver Mi Ruta])
    UC6([Dar examen semanal])
    UC7([Ver ranking e historial])
    UC8([Preguntar al tutor])
    UC9([Comprar Premium])
    UC10([Ver y guardar aportes])
    UC11([Reportar un problema])
    UC12([Pedir cuenta de docente])
    UC13([Enviar clase / programar en vivo])
    UC14([Subir aporte])
    UC15([Publicar versión y contenido])
    UC16([Aprobar pagos])
    UC17([Moderar docentes y aportes])
    UC18([Ver estudiantes y analítica])
    UC19([Revisar estado del sistema])
  end

  P --- UC1 & UC2 & UC3 & UC4 & UC5 & UC6 & UC7 & UC8 & UC9 & UC10 & UC11 & UC12
  D --- UC13 & UC14
  A --- UC15 & UC16 & UC17 & UC18 & UC19
  UC8 -.-> G
  UC9 -.-> C
  UC4 -. «include» .-> UC5
  UC2 -. «include» .-> UC3
```

Un docente también es usuario: puede ser postulante a la vez.

## 2.2 Modelo de dominio

Entidades principales y cómo se relacionan (nombres como en el código).

```mermaid
classDiagram
  class UsuarioAcademiapp {
    uid
    correo
    nombre
    rol: estudiante|administrador
    estado: activo|inactivo
    carreraPostulada
    premiumHasta
  }
  class Matricula {
    usuarioId
    versionId
    fechaInicioAcademico
    fechaFin
    retomaEl
    estado: programada|activa|suspendida|finalizada
  }
  class VersionAcademica {
    codigo
    nombre
    fechaApertura
    fechaCorte
    estado
  }
  class Curriculo { areas, cursos, temas }
  class Tema { cursoId, orden, habilidades }
  class Evaluacion { temaId, nivel }
  class Pregunta { enunciado, opciones }
  class Clave { correcta, solucion }
  class IntentoEvaluacion { puntaje }
  class Evidencia {
    habilidadId
    resultado
    dificultad
    fecha
  }
  class EstadoDominio { valor, nivel: bajo|medio|alto }
  class Recomendacion { tipo: reforzar|practicar|profundizar; prioridad }
  class ExamenSemanal { versionId, semana }
  class Simulacro { nota, tiempo, enviadoEn }
  class Pago { metodo, operacion, monto, estado }
  class Cupon { tipo, valor, usos, vence }
  class Docente { redes }
  class Aporte { tipo, temaId, estado }

  UsuarioAcademiapp "1" --> "0..*" Matricula
  Matricula "*" --> "1" VersionAcademica
  VersionAcademica "1" --> "1" Curriculo
  Curriculo "1" --> "205" Tema
  Tema "1" --> "0..*" Evaluacion
  Evaluacion "1" --> "*" Pregunta
  Pregunta "1" --> "1" Clave : separada y cerrada
  Matricula "1" --> "*" IntentoEvaluacion
  IntentoEvaluacion "1" --> "*" Evidencia
  Evidencia "*" --> "1" EstadoDominio : BKT
  EstadoDominio "1" --> "1" Recomendacion
  Matricula "1" --> "*" Simulacro
  Simulacro "*" --> "1" ExamenSemanal
  UsuarioAcademiapp "1" --> "*" Pago
  Pago "*" --> "0..1" Cupon
  UsuarioAcademiapp "1" --> "0..1" Docente
  Docente "1" --> "*" Aporte
  Aporte "*" --> "0..1" Tema
```

## 2.3 Modelo de datos (Firestore)

Firestore es una base de documentos: se diseñó **por consulta**, no por
tablas. Reglas de diseño:

1. **Ids con significado** para que una lectura directa reemplace a una
   consulta y para impedir duplicados: `progreso_clases/{uid}__{version}__{tema}`,
   `simulacros/{uid}__{examen}`, `pagos/{metodo}__{operacion}`.
2. **Documentos agregados** para lo que se lee siempre junto:
   `curriculos/{version}` (todo el temario en 1 lectura) y
   `publicaciones_version/{version}`.
3. **Lo secreto en otra colección**: `preguntas` (pública) y
   `claves_preguntas` (solo servidor).
4. **Lo que se cuenta, se guarda contado**: corazones con contador ±1 en el
   mismo lote; cuotas por día en `uso_tutor`.

```mermaid
erDiagram
  usuarios ||--o{ matriculas : "usuarioId"
  versiones_academicas ||--|| curriculos : "id = version"
  versiones_academicas ||--|| publicaciones_version : "id = version"
  versiones_academicas ||--o{ matriculas : "versionId"
  usuarios ||--o{ progreso_clases : "uid__version__tema"
  evaluaciones ||--o{ preguntas : "evaluacionId"
  preguntas ||--|| claves_preguntas : "mismo id"
  usuarios ||--o{ intentos_evaluacion : "uid__intentoId"
  intentos_evaluacion ||--o{ respuestas : ""
  respuestas ||--|| evidencias : ""
  examenes_semanales ||--o{ preguntas_semanales : ""
  preguntas_semanales ||--|| claves_semanales : "mismo id"
  usuarios ||--o{ simulacros : "uid__examen"
  usuarios ||--o{ pagos : "metodo__operacion"
  cupones ||--o{ pagos : "cupon"
  usuarios ||--o| solicitudes_docente : "uid"
  usuarios ||--o| docentes : "uid"
  docentes ||--o{ clases_docente : ""
  docentes ||--o{ en_vivos : ""
  docentes ||--o{ aportes : ""
  usuarios ||--o{ reportes : ""
  usuarios ||--o{ uso_tutor : "uid__dia"
```

Colecciones completas (más de 50 declaradas en `firestore.rules`; todo lo demás queda cerrado), con quién
escribe cada una: [`docs/ARQUITECTURA.md`, sección Datos](../ARQUITECTURA.md).

## 2.4 Diagramas de secuencia

### Registro con Google y preparación del plan

```mermaid
sequenceDiagram
  actor P as Postulante
  participant App as App Flutter
  participant Auth as Firebase Auth
  participant FS as Firestore
  participant F as Functions: prepararCuenta

  P->>App: Entrar con Google
  App->>Auth: signIn (popup web / hoja nativa Android)
  Auth-->>App: uid
  App->>FS: get usuarios/{uid}
  alt sin perfil
    App-->>P: Completar perfil (nombre, carrera)
    P->>App: Guardar
    App->>FS: set usuarios/{uid} (estudiante activo)
  end
  App->>F: prepararCuenta()
  F->>FS: versión vigente, matrícula activa?
  alt alumno nuevo
    F->>FS: crea matrícula + prueba gratis (premiumHasta)
  end
  F-->>App: fechaInicio, fin de prueba
  App-->>P: Bienvenida y temas del día
```

### Práctica corregida en el servidor y actualización del dominio

```mermaid
sequenceDiagram
  actor P as Postulante
  participant App
  participant F as Functions: enviarIntentoEvaluacion
  participant FS as Firestore

  P->>App: Empieza práctica (intentoId al azar)
  App->>FS: lee preguntas (sin claves)
  P->>App: Responde y envía
  App->>F: {evaluacionId, intentoId, respuestas}
  F->>FS: ¿existe intentos_evaluacion/{uid}__{intentoId}?
  alt ya existe (reintento)
    F-->>App: la corrección guardada
  else nuevo
    F->>FS: lee claves_preguntas
    F->>F: califica (0-100)
    F->>FS: respuestas + evidencias (en tandas) y al final el intento
    F-->>App: corrección
  end
  App->>App: BKT recalcula EstadoDominio
  App-->>P: Resultado, mensaje del puma y Mi Ruta actualizada
```

### Examen semanal (un solo intento)

```mermaid
sequenceDiagram
  actor P as Postulante
  participant App
  participant F as Functions
  participant FS as Firestore

  App->>F: estadoExamenSemanal()
  F-->>App: abierto (sábado de la semana N)
  P->>App: Confirmar «un solo intento»
  App->>F: iniciarSimulacro()
  F->>FS: create simulacros/{uid}__{examen}
  Note over F,FS: create() falla si ya existe → no hay segundo intento
  F-->>App: preguntas + hora de vencimiento
  P->>App: Envía (o se envía solo al vencer)
  App->>F: enviarSimulacro(respuestas)
  F->>FS: transacción: si ya enviado, devuelve la primera nota
  F-->>App: nota por sección
  App->>F: rankingSemanal()
  F-->>App: top 10 + mi puesto
```

### Pago web con Culqi

```mermaid
sequenceDiagram
  actor P as Postulante
  participant W as /premium/ (web)
  participant CQ as Culqi Checkout
  participant F as Functions
  participant FS as Firestore

  W->>F: cotizarPremiumWeb(cupón?)
  F-->>W: monto
  P->>CQ: Yape o tarjeta
  CQ-->>W: token
  W->>F: cobrarPremiumWeb(token)
  F->>CQ: cargo con llave secreta
  alt 3DS
    CQ-->>F: requiere autenticación
    F-->>W: pedir 3DS
    P->>CQ: OTP
    W->>F: cobrarPremiumWeb(token, 3DS)
  end
  CQ-->>F: cargo aprobado
  F->>FS: premiumHasta += 90 días, pago, uso del cupón
  F-->>W: Premium activo
```

## 2.5 Diagramas de estado

### Matrícula y plan

```mermaid
stateDiagram-v2
  [*] --> programada: prepararCuenta (inicio futuro)
  programada --> activa: llega su día 1
  state activa {
    [*] --> avanzando
    avanzando --> enPausa: terminó la prueba o el Premium
    enPausa --> avanzando: paga (retomaEl = lunes)
  }
  activa --> suspendida: admin suspende
  suspendida --> activa: admin reactiva
  activa --> finalizada: termina la versión
  finalizada --> [*]
```

Los estados guardados son `programada`, `activa`, `suspendida` y
`finalizada` (`EstadoMatricula`). La pausa no es un estado guardado: se
calcula con `premiumHasta` y `retomaEl` (`lib/features/enrollment/domain/pausa_plan.dart`).

### Aporte

Transiciones validadas por el servidor (`functions/src/aportes/decision.js`):

```mermaid
stateDiagram-v2
  [*] --> subiendo: pedirSubidaAporte
  subiendo --> descartada: venció (1 h) o archivo inválido
  subiendo --> pendiente: confirmarSubidaAporte
  pendiente --> aprobada: admin aprueba (se publica)
  pendiente --> rechazada: admin rechaza (motivo)
  aprobada --> oculta: admin oculta
  oculta --> aprobada: volver a publicar
  rechazada --> pendiente: reabrir
```

## 2.6 Diseño de la interfaz

Principios (ver cap. 7 para capturas):

- **Paleta 60-30-10:** negro de fondo, vidrio translúcido para tarjetas y
  celeste `#7CC4FF` como acento; el panel usa grafito y ámbar para no
  confundirse con la app.
- **Mascota:** el puma (identidad ayacuchana) acompaña la carga, los
  resultados y las notificaciones; el tutor usa una esfera de puntos que
  gira y late al hablar.
- **Navegación por pestañas** en el alumno (Inicio, Cursos, Exámenes,
  Progreso y Perfil; cuando Aportes está encendido para el alumno, ocupa la
  última pestaña) y
  **menú lateral** en el panel.
- **Lectura amigable:** LaTeX para fórmulas, figuras ampliables, voz en
  español con acento peruano o latino cuando el dispositivo la tiene.
