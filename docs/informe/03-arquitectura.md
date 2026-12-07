# 3. Arquitectura de alto y bajo nivel

## 3.1 Estilo arquitectónico

Sinchi es un **cliente rico + backend serverless (BaaS)**:

- El **cliente** (Flutter) contiene la mayor parte de la lógica de
  presentación y del dominio que no involucra dinero ni notas
  (calendario, BKT, seguimiento de la clase).
- **Firebase** pone la base de datos, la autenticación, los archivos y el
  hosting; las **reglas de seguridad** hacen de capa de autorización.
- **Cloud Functions** concentra lo que no se le puede confiar al cliente:
  corregir, cobrar, matricular, contar cuotas y hablar con la IA.

Dentro del cliente se aplica una **arquitectura por capas inspirada en
Clean Architecture**, organizada por módulos de negocio (*feature-first*).

## 3.2 Alto nivel: contexto (C4 nivel 1)

```mermaid
flowchart TB
  P([Postulante<br/>Android / navegador])
  D([Docente])
  A([Administrador<br/>navegador])
  S[[Sinchi<br/>app, panel y servidor]]
  G[(Google Gemini<br/>IA del tutor)]
  CQ[(Culqi<br/>Yape y tarjeta)]
  GP[(Google Play Billing)]
  GO[(Google OAuth)]
  M[(Gmail SMTP<br/>constancias)]

  P -->|estudia, practica, paga| S
  D -->|clases, en vivos, aportes| S
  A -->|administra| S
  S -->|preguntas del tutor| G
  S -->|cobros web| CQ
  S -->|verifica compras| GP
  S -->|inicio de sesión| GO
  S -->|Libro de Reclamaciones| M
```

## 3.3 Alto nivel: contenedores (C4 nivel 2)

```mermaid
flowchart LR
  subgraph Clientes
    FL[Apps Flutter<br/>Android · /app/ · /admin/]
    LAND[Portada, /premium/<br/>y páginas legales]
  end

  subgraph Firebase[Firebase · sinchi-165c8]
    HOST[Hosting + CDN]
    AUTH[Authentication]
    FS[(Firestore · nam5<br/>+ reglas)]
    ST[(Storage · US-EAST1)]
    FN[Cloud Functions v2<br/>Node 22 · 24 funciones<br/>maxInstances 10]
    SEC[Secret Manager]
  end

  EXT[Gemini · Culqi<br/>Google Play · Gmail]

  HOST -->|sirve archivos| FL
  HOST -->|sirve archivos| LAND
  FL -->|inicio de sesión| AUTH
  FL -->|lee y escribe con reglas| FS
  FL -->|archivos con reglas| ST
  FL -->|callable HTTPS| FN
  LAND -->|callable HTTPS| FN
  FN --> FS
  FN --> ST
  FN --> SEC
  FN --> EXT
```

| Contenedor | Tecnología | Responsabilidad |
|---|---|---|
| App del alumno | Flutter 3.47.7 (Android, web) | Estudiar, practicar, exámenes, tutor, Premium, aportes |
| Panel | Flutter web (otra entrada del mismo proyecto) | Administración; reutiliza el dominio de la app |
| Páginas estáticas | HTML/CSS/JS en `hosting/` | Portada, pago con Culqi, legales, Libro de Reclamaciones |
| Cloud Functions | Node 22, `firebase-functions` v2 | Corrección, exámenes, pagos, matrícula, IA, aportes, reclamos |
| Firestore | Base NoSQL de documentos | Datos de negocio; reglas como autorización |
| Storage | Archivos | Narraciones, figuras, comprobantes, aportes |
| Hosting | CDN global con SSL | Sirve app, panel y páginas |

### Cloud Functions por módulo

| Módulo (`functions/src/`) | Funciones |
|---|---|
| `assessment` | `enviarIntentoEvaluacion` |
| `examenes` | `revisarPreguntaExamen`, `estadoExamenSemanal`, `iniciarSimulacro`, `enviarSimulacro`, `rankingSemanal`, `historialExamenesSemanales` |
| `tutor` | `preguntarTutor` |
| `contenido` | `generarPreguntas` |
| `cuenta` | `prepararCuenta`, `eliminarMiCuenta`, `eliminarCuentaAlumno` |
| `premium` | `cotizarPremiumWeb`, `cobrarPremiumWeb`, `verificarCompraPlay` |
| `aportes` | `pedirSubidaAporte`, `confirmarSubidaAporte`, `decidirAporte`, `marcarAporte`, `pedirTemaAporte`, `prepararDescargaAporte`, `limpiarSubidasAportes` (programada cada hora) |
| `reclamos` | `registrarReclamo` |
| `sistema` | `estadoSistema` |

## 3.4 Bajo nivel: capas de un módulo

```mermaid
flowchart TB
  subgraph presentation[presentation · Flutter]
    PG[Páginas y widgets<br/>reciben interfaces por constructor]
  end
  subgraph domain[domain · Dart puro]
    SV[Servicios / casos de uso]
    EN[Entidades y valores]
    RP[[Interfaces de repositorio]]
  end
  subgraph infrastructure[infrastructure · Firebase]
    IMP[Repositorios Firestore<br/>servicios Cloud Functions]
  end
  DEP[lib/app/dependencias.dart<br/>único lugar que elige implementaciones]

  PG --> SV
  SV --> EN
  SV --> RP
  IMP -. implementa .-> RP
  DEP --> IMP
  DEP --> PG
  T[Pruebas] -. datos falsos .-> RP
```

Reglas:

- `domain` no importa Flutter ni Firebase → se prueba sin emulador.
- `presentation` no crea repositorios: los recibe. Por eso las pruebas de
  widgets usan *fakes* (`test/features/*/fakes_*.dart`).
- Un módulo no importa la `presentation` de otro; quien abre la pantalla
  le pasa lo que necesita.
- Sin contenedor de inyección ni gestor de estado externo (`setState` y
  constructores). Decisión documentada en `docs/ARQUITECTURA.md`.

Estructura de carpetas:

```
lib/
  main.dart, main_admin.dart     entradas (app y panel)
  app/                           composición: dependencias, sesión, pestañas, Inicio
  core/                          piezas visuales y utilidades comunes
  features/<módulo>/
    domain/ infrastructure/ presentation/
  admin/<sección>/               modelo (Dart puro) + repositorio + páginas
functions/
  index.js                       registra las funciones
  src/<módulo>/                  lógica; src/comun/ (plan, pausa, estudiante)
  test/                          node --test
reglas/reglas.test.js            pruebas de firestore.rules con el emulador
tool/                            scripts de carga (simulan; escriben con --apply)
specs/, .specify/                especificaciones (SDD)
```

## 3.5 Bajo nivel: ejemplo de clases (módulo `student_model` + `adaptive_engine`)

```mermaid
classDiagram
  class ParametrosBkt {
    +double conocimientoInicial = 0.20
    +double aprendizaje = 0.10
    +double adivinanza = 0.25
    +double desliz = 0.10
  }
  class ModeloBktService {
    +actualizarPorRespuesta(conocimiento, correcta, p) double
    +aplicarAprendizaje(posterior, p) double
    +actualizarConocimiento(conocimiento, correcta, p) double
  }
  class CalcularEstadoDominioService {
    +calcular(evidencias) EstadoDominio
    -_clasificarNivel(conocimiento) NivelDominio
  }
  class RepositorioEvidencia {
    <<interface>>
    +obtenerDeMatricula(matriculaId) RegistroEvidencias
  }
  class RepositorioEvidenciaFirestore
  class AdaptiveEngineService {
    +generarRecomendacion(estado, fecha) Recomendacion
    +construirMiRuta(estados, fecha) List~Recomendacion~
  }
  class EstadoDominio {
    +habilidadId
    +valor
    +NivelDominio nivel
    +modeloVersion
  }
  class Recomendacion {
    +TipoRecomendacion tipo
    +int prioridad
  }

  CalcularEstadoDominioService --> ModeloBktService
  CalcularEstadoDominioService --> ParametrosBkt
  CalcularEstadoDominioService ..> EstadoDominio
  RepositorioEvidenciaFirestore ..|> RepositorioEvidencia
  AdaptiveEngineService ..> EstadoDominio
  AdaptiveEngineService ..> Recomendacion
```

Fórmula aplicada por `ModeloBktService` ante una respuesta:

- Correcta: P(L|c) = P(L)(1−S) / [P(L)(1−S) + (1−P(L))G]
- Incorrecta: P(L|i) = P(L)S / [P(L)S + (1−P(L))(1−G)]
- Aprendizaje: P(L)' = P(L|·) + (1−P(L|·))·T

con S = desliz, G = adivinanza, T = aprendizaje. Nivel: bajo < 0,50 ≤
medio < 0,80 ≤ alto.

## 3.6 Despliegue

```mermaid
flowchart LR
  DEV[PC del desarrollador] -->|git push / PR| GH[GitHub<br/>elvisllampasi27-oss/academiapp_v2]
  GH -->|Actions: CI| CI[format · analyze · flutter test<br/>node test · reglas con emulador]
  CI -->|merge a main · CD| DEP[flutter build web x2<br/>firebase deploy]
  DEP --> HOST[Firebase Hosting · CDN<br/>sinchi-165c8.web.app]
  DEP --> FN[Cloud Functions us-central1]
  DEP --> RULES[Reglas e índices]
  DEV -->|flutter build apk / appbundle| PLAY[Google Play<br/>pruebas internas]
  HOST --> U1[Navegador]
  PLAY --> U2[Android]
```

| Entorno | Proyecto | Uso |
|---|---|---|
| Producción | `sinchi-165c8` (plan Blaze) | Alumnos reales |
| Prácticas | `academiapp-v2-7b9ce` (alias `curso`) | Pruebas manuales |
| Local | Emuladores de Functions, Firestore y Storage | Desarrollo y pruebas de reglas |

## 3.7 Decisiones de arquitectura

| Decisión | Alternativa descartada | Por qué |
|---|---|---|
| Flutter para Android y web | Nativo + React | Un solo código y un solo desarrollador |
| Firebase (BaaS) | Servidor propio (Node + PostgreSQL) | Sin servidores que mantener; escala solo; plan gratuito para empezar |
| Corrección en Functions | Corregir en el cliente | Las claves no pueden llegar al celular |
| Temario en 1 documento | Un documento por tema | 1 lectura en vez de 205 al abrir la app |
| `setState` + constructores | Bloc / Riverpod | Suficiente para el tamaño; menos código |
| BKT con parámetros fijos | Modelo entrenado | Sin datos históricos todavía; se guarda `modeloVersion` para recalibrar |
| Aportes como experimento con interruptor | Integrarlo fijo | Se puede apagar sin tocar el resto (ADR 0001) |
