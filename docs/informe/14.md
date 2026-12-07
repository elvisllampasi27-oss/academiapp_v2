# 14. Código fuente y base de datos en GitHub

Repositorio: **`github.com/elvisllampasi27-oss/academiapp_v2`** (público).

Todo lo que hace falta para reconstruir Sinchi está en el repositorio:
el código, la **estructura y la seguridad de la base de datos**, los datos
iniciales, las pruebas, las especificaciones y los flujos de CI/CD. Lo único
que no está son los secretos y los datos privados de los alumnos (§14.4).

## 14.1 Estructura del repositorio

```text
academiapp_v2/
├── lib/                    App del alumno y panel (Flutter, Dart)
│   ├── features/<módulo>/  domain · infrastructure · presentation (cap. 3)
│   ├── admin/              Panel de control
│   ├── app/                Composición: rutas, pestañas, dependencias
│   └── core/               Utilidades compartidas
├── functions/              Backend: Cloud Functions (Node 22), una carpeta por módulo
├── firestore.rules         ┐
├── firestore.indexes.json  │ Base de datos: seguridad, índices y almacenamiento
├── storage.rules           │ (los despliega el CD)
├── storage.cors.json       ┘
├── tool/                   Scripts del administrador: datos iniciales y utilidades
├── test/  functions/test/  reglas/  tool/test/  k6/test/    Pruebas (cap. 5)
├── integration_test/       Pruebas E2E (cap. 6)
├── k6/                     Pruebas de carga (cap. 13)
├── hosting/                Portada, páginas legales y de pago (sitio estático)
├── android/ web/ ios/ …    Plataformas de Flutter
├── .specify/  specs/       SDD: constitución, plantillas y 17 especificaciones (cap. 4)
├── docs/                   Arquitectura, ADR, CD, lanzamiento, informe
└── .github/workflows/      ci.yml · e2e.yml · cd.yml · carga.yml (cap. 12)
```

## 14.2 La base de datos en el repositorio

Firestore no tiene un esquema fijo como SQL; en Sinchi el esquema vive en
cuatro lugares versionados:

| Qué | Archivo | Para qué |
|---|---|---|
| **Seguridad (el «esquema» real)** | `firestore.rules` (746 líneas) | Declara cada colección, quién lee y escribe, qué campos y con qué valores. Lo no declarado queda cerrado |
| **Índices** | `firestore.indexes.json` | Los 5 índices compuestos (cap. 9) |
| **Archivos** | `storage.rules`, `storage.cors.json` | Videos, PDF, fotos y audios: quién sube y quién descarga |
| **Modelo documentado** | `docs/ARQUITECTURA.md` §Datos, cap. 2 §2.3 | Cada colección, quién escribe y por qué el id tiene esa forma; diagrama entidad-relación |
| **Pruebas del esquema** | `reglas/reglas.test.js` | 34 pruebas de las reglas en el emulador (cap. 5) |

El CD despliega reglas e índices con el código, así la base de datos de
producción siempre coincide con el repositorio:

```text
firebase deploy --only hosting,firestore:rules,firestore:indexes,storage
```

### Datos iniciales (seeds)

| Script | Carga | Desde |
|---|---|---|
| `tool/seed_academico_v2.js` | Ciclo, 17 cursos y 205 temas (`curriculos`, `publicaciones_version`…) | `tool/curriculo_v1.json` |
| `tool/cargar_material.js` | Videos, separatas y contenidos de cada tema | `tool/material.json` |
| `tool/cargar_evaluaciones.js` | Quizzes (preguntas y, aparte, claves) | JSON local (formato en `tool/preguntas.ejemplo.json`) |
| `tool/cargar_examenes.js` | Exámenes pasados y sus figuras | Carpeta local con los exámenes |
| `tool/cargar_seminarios.js` | Seminarios de YouTube | `tool/seminarios.json` |
| `tool/hacer_admin.js` | Permiso de administrador a una cuenta | Correo |
| `tool/cambiar_proyecto.js` | Mueve todo a otro proyecto de Firebase | ID del proyecto |

Todos funcionan igual: **sin `--apply` solo muestran lo que harían**; con
`--apply` escriben. Usan ids determinísticos, así que correrlos dos veces
actualiza en vez de duplicar. Tienen sus pruebas en `tool/test/`. El
procedimiento completo para levantar Sinchi en un proyecto nuevo está en
`docs/LANZAMIENTO.md`.

```mermaid
flowchart LR
  R[(Repositorio GitHub)] -->|CD| P1[Reglas e índices<br/>de Firestore y Storage]
  R -->|CD| P2[Hosting: app, panel, portada]
  R -->|CD si cambió functions/| P3[Cloud Functions]
  R -->|node tool/... --apply<br/>desde la PC del admin| P4[Datos iniciales:<br/>temario, material, quizzes,<br/>exámenes, seminarios]
  P1 & P2 & P3 & P4 --> FB[(Proyecto Firebase<br/>sinchi-165c8)]
```

## 14.3 Flujo de trabajo

```mermaid
gitGraph
  commit id: "main"
  branch "docs/informe-8-9"
  checkout "docs/informe-8-9"
  commit id: "git am del patch"
  checkout main
  merge "docs/informe-8-9" id: "Rebase and merge" type: HIGHLIGHT
  commit id: "CD → producción"
```

1. Cada cambio va en una **rama** (`feat/…`, `fix/…`, `docs/…`); para
   funcionalidades nuevas, la rama lleva el número de su spec
   (`feat/017-dominio-dns-cdn`).
2. Se abre un **pull request** contra `main`.
3. **GitHub Actions** corre las cuatro revisiones: CI (`app`, `node`,
   `reglas`) y E2E. El PR solo se fusiona con todo en verde.
4. Se fusiona con **Rebase and merge** (historia lineal, sin commits de
   merge).
5. El **CD** despliega a producción después del CI de `main` (cap. 12).

**Mensajes de commit** con prefijo de tipo (Conventional Commits). En `main`,
de 95 commits (desde el 8 de noviembre de 2026): `feat` 29, `docs` 11,
`fix` 10, `style` 6, `chore` 5, `test` 4. Los pull requests llegan al #58.

## 14.4 Lo que no está en el repositorio, y por qué

El repositorio es público, así que `.gitignore` deja fuera:

| Qué | Por qué | Dónde vive |
|---|---|---|
| Claves de cuenta de servicio (`*-admin.json`, `serviceAccountKey*.json`) | Dan acceso total al proyecto | PC del admin; en el CD, secreto de GitHub (`docs/CD.md`) |
| `functions/.secret.local`, `.env.local` | Clave de Gemini para el emulador | PC del desarrollador; en producción, Secret Manager |
| `tool/banco_v1.json`, `/examenes/`, `tool/preguntas.json` | Traen las **respuestas correctas** | PC del admin; en Firestore en `claves_*` (solo el servidor las lee) |
| `hosting/app/`, `hosting/admin/` | Se compilan con `flutter build web` | Los genera el CD |
| `hosting/examenes/`, `hosting/temas/` | Figuras generadas por los scripts | Hosting; el CD las conserva (`tool/conservar_hosting.js`) |
| Datos de alumnos | Datos personales | Solo en Firestore, protegidos por las reglas |

## 14.5 Cómo levantarlo desde cero

```powershell
git clone https://github.com/elvisllampasi27-oss/academiapp_v2.git
cd academiapp_v2
flutter pub get
flutter test                                   # 423 pruebas
flutter run -d chrome                          # app del alumno
flutter run -d chrome -t lib/main_admin.dart   # panel de control
```

Contra un proyecto Firebase propio: `docs/LANZAMIENTO.md` (crear el
proyecto, `tool/cambiar_proyecto.js`, desplegar reglas e índices, cargar los
datos iniciales con `tool/`).

## 14.6 Evidencia

| Qué | Dónde |
|---|---|
| Código | `lib/`, `functions/`, `hosting/` |
| Base de datos versionada | `firestore.rules`, `firestore.indexes.json`, `storage.rules`, `tool/*.json` |
| Historial y pull requests | pestañas **Commits** y **Pull requests** del repositorio |
| Revisiones automáticas | pestaña **Actions** |
| Despliegues | **Deployments → produccion** en la portada del repositorio |
