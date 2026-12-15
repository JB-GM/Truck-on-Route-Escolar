# Descripción General

## ¿Qué es Truck on Route?

Sistema municipal de recolección de basura que conecta tres tipos de usuarios:

| Usuario | Acceso | Plataforma |
|---------|--------|------------|
| Administrador | Panel web con cuenta Keycloak | Flutter Web (PWA) |
| Chofer | App móvil con cuenta Keycloak | Flutter Android (APK) |
| Ciudadano | Consulta pública sin sesión | Flutter Android (APK) |

## Alcance

- Un municipio, aproximadamente 10 camiones.
- Sin registro ciudadano ni historial GPS persistente.
- Sin página de registro público: solo el administrador crea cuentas de choferes.

## Flujo principal

1. El administrador configura rutas, camiones y programa servicios del día.
2. El chofer inicia sesión en la app, acepta GPS y ejecuta su recorrido.
3. El ciudadano abre el mapa público y consulta qué ruta pasa cerca de su domicilio.
4. El administrador puede pausar por incidente, publicar avisos y chatear con choferes.
5. El chofer finaliza; el servicio se cierra y desaparece de rutas activas.

## Tecnologías principales

| Categoría | Tecnología | Versión |
|-----------|-----------|---------|
| API backend | Dart (Shelf) | Dart 3.13.2 |
| Panel web | Flutter Web (PWA) | Flutter 3.47.2 |
| App móvil | Flutter Android | Flutter 3.47.2 |
| Base de datos | PostgreSQL | 17.12 |
| Autenticación | Keycloak | 26.8.2 |
| Contenedores | Docker Compose | v2 |
| Despliegue web | Netlify | — |
| CI/CD | GitHub Actions | — |
| Control de versiones | Git + GitHub (GitFlow) | — |
