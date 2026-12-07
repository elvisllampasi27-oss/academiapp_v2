# Especificaciones de Sinchi

Cómo se trabaja con estas especificaciones: [`docs/SDD.md`](../docs/SDD.md).
Reglas que todas cumplen: [`.specify/memory/constitution.md`](../.specify/memory/constitution.md).

## Estados

- **retroactiva:** reconstruida a partir del producto ya construido; cada
  criterio apunta a la prueba automática que lo comprueba.
- **borrador:** con preguntas abiertas.
- **aprobada:** lista para planificar e implementar (SDD: antes del código).
- **implementada:** con código, pruebas y trazabilidad completa.

## Índice

| Id | Especificación | Estado | Rol principal |
|---|---|---|---|
| 001 | [Identidad y cuentas](001-identidad-cuentas/spec.md) | retroactiva | Postulante |
| 002 | [Matrícula, prueba gratis y plan diario](002-matricula-plan/spec.md) | retroactiva | Postulante |
| 003 | [Temario, cursos y clases](003-temario-clases/spec.md) | retroactiva | Postulante |
| 004 | [Prácticas con corrección en el servidor](004-practicas-correccion/spec.md) | retroactiva | Postulante |
| 005 | [Modelo del alumno (BKT) y ruta](005-modelo-alumno-ruta/spec.md) | retroactiva | Postulante |
| 006 | [Exámenes, examen semanal y ranking](006-examenes-ranking/spec.md) | retroactiva | Postulante |
| 007 | [Tutor con IA](007-tutor-ia/spec.md) | retroactiva | Postulante |
| 008 | [Premium, cupones y pagos](008-premium-pagos/spec.md) | retroactiva | Postulante, admin |
| 009 | [Docentes, clases y en vivos](009-docentes/spec.md) | retroactiva | Docente, admin |
| 010 | [Aportes](010-aportes/spec.md) | retroactiva | Docente, postulante, admin |
| 011 | [Comunicación: avisos, reportes, recordatorios, seminarios, narraciones, Libro de Reclamaciones](011-comunicacion/spec.md) | retroactiva | Todos |
| 012 | [Panel de administración](012-panel-administracion/spec.md) | retroactiva | Admin |
| 013 | [Despliegue continuo (CD)](013-despliegue-continuo/spec.md) | implementada | Desarrollador |
| 014 | [Caché de la web y del servidor](014-cache-hosting/spec.md) | implementada | Postulante |
| 015 | [Pruebas de punta a punta](015-pruebas-e2e/spec.md) | implementada | Desarrollador |
| 016 | [Pruebas de carga con k6](016-pruebas-carga-k6/spec.md) | implementada | Desarrollador |
| 017 | [Dominio propio, DNS y CDN](017-dominio-dns-cdn/spec.md) | borrador | Postulante |

## Nueva funcionalidad

1. Copiar `.specify/templates/spec-template.md` a `specs/NNN-nombre/spec.md`.
2. Seguir los pasos de [`docs/SDD.md`](../docs/SDD.md#cómo-se-pide-una-funcionalidad-nueva-paso-a-paso).
3. Agregar la fila a esta tabla.
