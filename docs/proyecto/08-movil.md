# Aplicación Móvil

## Descripción

Aplicación Flutter Android que sirve a dos tipos de usuarios:
- **Chofer**: con sesión Keycloak, opera su ruta asignada.
- **Ciudadano**: sin sesión, consulta el mapa de rutas públicas.

## Información del APK

| Campo | Valor |
|-------|-------|
| Package | `com.tuescuela.truck_on_route_mobile` |
| Redirect scheme OAuth | `com.tuescuela.truckonroute` |
| Modo | Release (firmado con debug key para demo) |
| Ubicación del APK | `apps/mobile/build/app/outputs/flutter-apk/app-release.apk` |
| Min SDK | Android 5.0+ |

## Funcionalidades

### Módulo Chofer (con sesión)
| Función | Descripción |
|---------|-------------|
| Login | PKCE con Keycloak — abre Chrome Custom Tab |
| Asignación | Ver ruta y camión del día |
| Recorrido | Iniciar, pausar, reanudar y finalizar servicio |
| GPS | Reporte de posición en tiempo real |
| Puntos | Marcar paradas como atendidas u omitidas |
| Chat | Mensajería con el administrador |
| Avisos | Ver avisos publicados por el municipio |

### Módulo Ciudadano (sin sesión)
| Función | Descripción |
|---------|-------------|
| Mapa | Ver rutas activas en el mapa |
| Ubicación | Detectar automáticamente la ruta más cercana |
| Búsqueda | Buscar punto de recolección manualmente |

## Estructura del código

```
apps/mobile/lib/
├── core/               # Cliente HTTP, theme
└── features/
    ├── auth/           # MobileAuthClient (PKCE con flutter_appauth)
    ├── chat/           # Mensajería chofer
    ├── citizen_map/    # Mapa ciudadano (sin sesión)
    ├── contact/        # Información de contacto
    ├── driver/         # Recorrido, GPS, puntos
    └── notices/        # Avisos municipales
```

## Configuración Android

```
android/app/src/main/
├── AndroidManifest.xml          # Permisos: INTERNET, ACCESS_FINE_LOCATION
├── res/xml/
│   └── network_security_config.xml  # Permite HTTP a localhost (adb reverse)
└── kotlin/com/tuescuela/truck_on_route_mobile/
    └── MainActivity.kt
```

Permisos declarados:
- `INTERNET` — Comunicación con API y Keycloak
- `ACCESS_COARSE_LOCATION` — GPS aproximado
- `ACCESS_FINE_LOCATION` — GPS preciso

## Compilación

```powershell
cd apps/mobile
flutter build apk --release `
  "--dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck" `
  "--dart-define=API_BASE_URL=http://localhost:8090" `
  "--dart-define=ALLOW_INSECURE_DEV_AUTH=true"
```

## Instalación para demo (USB)

```powershell
# Configurar túneles USB (repetir cada vez que se reconecta el cable)
adb reverse tcp:8090 tcp:8090
adb reverse tcp:8091 tcp:8091

# Instalar APK
adb install -r apps/mobile/build/app/outputs/flutter-apk/app-release.apk

# Lanzar app
adb shell am start -n com.tuescuela.truck_on_route_mobile/.MainActivity
```

O simplemente ejecutar `.\tools\start_demo.ps1` que hace todo automáticamente.

## Notas de seguridad

- `ALLOW_INSECURE_DEV_AUTH=true` habilita HTTP solo en entornos de demo local.
- `network_security_config.xml` permite HTTP únicamente a `localhost` y `127.0.0.1`.
- En producción real se requeriría HTTPS para Keycloak.
- El secreto del cliente de servicio (`truck-api-service`) nunca se incluye en el APK.
