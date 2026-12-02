# Reglas para personas e IA

- Leer README.md, CONTRIBUTING.md, docs/ESTANDARES.md y la spec de la tarea antes de editar.
- La entrega incluye API, PostgreSQL, APK Android y web administradora.
- Mantener el alcance escolar de specs/01-alcance.md. No agregar módulos ni infraestructura extra.
- SDD breve: criterio de aceptación y contrato primero, implementación después.
- api/openapi.yaml contiene solo endpoints implementados. specs/02-contrato.md es el diseño pendiente.
- No trabajar en main. Un issue, una rama y un PR; revisión de otro integrante.
- API monolítica modular: controlador HTTP, servicio y repositorio. Flutter: carpetas por funcionalidad.
- No introducir otra tecnología, gestor de estado o dependencia sin acuerdo en el issue.
- Ciudadano anónimo; roles Keycloak administrador y chofer. No registro público.
- No almacenar contraseñas en PostgreSQL ni omitir autorización al implementar endpoints privados.
- No agregar endpoints de negocio hasta tener middleware de JWT y pruebas 401/403.
- No subir .env, tokens, imágenes privadas, volúmenes, contraseñas ni APK a Git.
- Coordinar cambios en contrato, esquema, dependencias y compose en el issue.
- API: dart format --output=none --set-exit-if-changed ., dart analyze, dart test.
- Cada app: dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test.
- Verificar build web/APK al integrar. Indicar qué se ejecutó y qué falta; no confundir base con producto terminado.
