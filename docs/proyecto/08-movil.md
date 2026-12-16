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
| Min SDK | API 24 (Android 7.0) |

## Funcionalidades

### Módulo Chofer (con sesión)
| Función | Descripción |
|---------|-------------|
| Login | PKCE con Keycloak — abre Chrome Custom Tab; el primer acceso pide cambiar la contraseña temporal |
| Asignación | Ver ruta y camión del día |
| Recorrido | Iniciar, pausar con motivo, reanudar y finalizar servicio |
| GPS | Publica la posición del camión cada 60 s mientras el recorrido está activo |
| Puntos | Marcar paradas como atendidas u omitidas |
| Chat | Mensajería con el administrador (texto e imágenes) |
| Contacto | Teléfono municipal y contacto del administrador |

### Módulo Ciudadano (sin sesión)
| Función | Descripción |
|---------|-------------|
| Rutas | Lista de rutas en recorrido; con permiso de ubicación muestra primero la más cercana |
| Búsqueda | Buscar la ruta por nombre si no hay ubicación |
| Mapa | Trazado (gris recorrido, verde pendiente), puntos y camión sobre OpenStreetMap |
| Llegada aproximada | ETA por punto y estado del camión (en pausa, sin actualización, sin ubicación) |
| Aviso de cercanía | Opcional, con la app abierta: avisa cuando el camión está a 5 min o menos |
| Avisos | Ver avisos publicados por el municipio |
| Contacto | Llamada, correo o WhatsApp al municipio |

## Estructura del código

```
apps/mobile/lib/
├── core/               # Cliente HTTP (api_client.dart)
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
