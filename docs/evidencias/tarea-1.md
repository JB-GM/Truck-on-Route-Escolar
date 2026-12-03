# Tarea 1 · evidencia A3

Responsable: JB-GM. Fecha: 2026-12-03. Base probada: `67b278c4eed0485483e2845db31e5fa1c5f8db6a`
con los cambios de scripts de la rama `fix/2-shared-environment`; el commit de entrega
queda identificado por el PR. Windows / Windows PowerShell 5.1 y Docker Desktop.
Configuración pública: [ENTORNO_DEMO.md](../ENTORNO_DEMO.md).

## Ejecutado

- tools/test_environment.ps1: 13 casos aislados aprobados (sin leer/modificar .env real).
  Incluyen host inicial/guardado/expreso, entradas inválidas, incompatibilidad de
  issuer/origen/puertos, ausencia de secretos exportados y lectura sin mutación.
- Parser PowerShell: todos los scripts de tools sin errores de sintaxis.
- tools/check_environment.ps1 antes y después del arranque: /ready 200, issuer exacto,
  claves públicas disponibles y CORS para http://192.168.14.51:4200 correctos.
- tools/start_local.ps1 sin PublicHost: reutilizó 192.168.14.51; actualizó Keycloak,
  informó «Sin migraciones pendientes», construyó API y terminó con /ready disponible.
- docker compose config --quiet: correcto. Los cuatro servicios están ejecutándose.
- Comparación antes/después: 4 camiones, 3 rutas, 3 choferes, 3 servicios, 1 mensaje
  y 5 migraciones, sin cambios. Una imagen en chat_images conserva la misma huella
  SHA-256. No se borraron volúmenes ni se modificaron datos de negocio para la prueba.
- Variable pública GitHub TRUCK_PUBLIC_HOST fijada y leída como 192.168.14.51;
  antes faltaba y CI usaba la IP de ejemplo. No es una credencial.
- git diff --check sin errores de contenido. La tarea no cambia Dart, SQL, OpenAPI
  ni dependencias; no se repitieron suites/builds Flutter de la integración anterior.

## Pendiente de aceptación conjunta

No se afirma arranque desde una segunda clonación ni acceso desde otro equipo o
teléfono en esta prueba. Ejecutar los comandos de ENTORNO_DEMO desde un integrante
y registrar el resultado. Tampoco se recompiló APK/web ni se verificó login físico;
corresponde a los siguientes pasos de aceptación. A3 queda con esta evidencia parcial;
el issue #2 permanece abierto. A1 (editor de desvíos) todavía no se modifica.
