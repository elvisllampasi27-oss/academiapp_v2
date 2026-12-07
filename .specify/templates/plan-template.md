# Plan técnico: [NOMBRE]

- **Especificación:** [`spec.md`](spec.md)
- **Fecha:** AAAA-MM-DD

## 1. Resumen técnico

[En 3-5 líneas: qué piezas se tocan y cómo llega el cambio al alumno y al panel.]

## 2. Contexto técnico

| Tema | Decisión |
|---|---|
| App / panel | Flutter 3.47.7 (Android y web) |
| Servidor | Cloud Functions Node 22 (`us-central1`) / ninguno |
| Datos | Colecciones nuevas o campos nuevos |
| Reglas | Cambios en `firestore.rules` / `storage.rules` |
| Configuración | Interruptor o valor en `config/...` |

## 3. Revisión contra la constitución

| Artículo | ¿Cumple? | Nota |
|---|---|---|
| I. La especificación manda | ✅ | |
| II. Dominio sin Firebase | | |
| III. El servidor decide plata y notas | | |
| IV. Reglas niegan lo no declarado | | |
| V. Pruebas y CI verde | | |
| VI. Fallar cerrado y poder apagar | | |
| VII. Rastro del panel | | |
| VIII. Pensado para el postulante | | |
| IX. Simple antes que ingenioso | | |
| X. Costos bajo control | | |

## 4. Diseño

### Modelo de datos

```
coleccion/{id}
  campo: tipo   // para qué
```

### Archivos

| Capa | Archivo | Cambio |
|---|---|---|
| Dominio | `lib/features/x/domain/...` | nuevo |
| Infraestructura | `lib/features/x/infrastructure/...` | nuevo |
| Presentación | `lib/features/x/presentation/...` | nuevo |
| Composición | `lib/app/dependencias.dart` | registrar |
| Panel | `lib/admin/...` | |
| Reglas | `firestore.rules` + `reglas/reglas.test.js` | |

### Secuencia

```mermaid
sequenceDiagram
  actor A as Alumno
  participant App
  participant FS as Firestore
  A->>App: acción
  App->>FS: lectura/escritura
```

## 5. Estrategia de pruebas

| Nivel | Qué se prueba | Archivo |
|---|---|---|
| Unitaria | | `test/...` |
| Widget | | |
| Reglas | | `reglas/reglas.test.js` |
| E2E | | `integration_test/...` |

## 6. Despliegue

[Qué se despliega: hosting, funciones, reglas. Lo hace el CD al fusionar a main.]
