# Guía de Inicio Rápido

## Requisitos previos

- Docker Desktop (con soporte de contenedores Linux)
- Flutter 3.47.2 / Dart 3.13.2
- Android SDK + JDK 17
- Git
- Chrome
- VS Code con extensiones Dart y Flutter

## Clonar e iniciar (primera vez)

```powershell
git clone https://github.com/JB-GM/Truck-on-Route-Escolar.git
cd Truck-on-Route-Escolar
.\tools\start_local.ps1
```

El script crea `.env` automáticamente, arranca Docker, aplica migraciones y crea la cuenta de administrador.

## Iniciar para demo (sesiones posteriores)

```powershell
# Con Docker Desktop ya abierto y el teléfono conectado por USB:
.\tools\start_demo.ps1
```

Esto inicia todo: Docker, túneles USB, app en el teléfono y servidor web local.

## Accesos locales

| Servicio | URL | Credenciales |
|---------|-----|-------------|
| Panel web admin | `http://localhost:4200` | `admin01` / (ver `.local/ACCESS.txt`) |
| Panel web (Netlify) | `https://adorable-yeot-487979.netlify.app` | `admin01` / mismas credenciales |
| API | `http://localhost:8090` | — |
| Keycloak admin | `http://localhost:8091` | `admin` / `KEYCLOAK_ADMIN_PASSWORD` |
| pgAdmin | `http://localhost:5090` | `admin@example.com` / `PGADMIN_PASSWORD` |

## Instalar APK en teléfono

```powershell
# Conectar teléfono por USB con depuración USB activada, luego:
adb reverse tcp:8090 tcp:8090
adb reverse tcp:8091 tcp:8091
adb install -r apps/mobile/build/app/outputs/flutter-apk/app-release.apk
```

## Compilar APK (si se necesita recompilar)

```powershell
cd apps/mobile
flutter build apk --release `
  "--dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck" `
  "--dart-define=API_BASE_URL=http://localhost:8090" `
  "--dart-define=ALLOW_INSECURE_DEV_AUTH=true"
```

## Compilar y desplegar panel web

```powershell
cd apps/admin
flutter build web --release `
  "--dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck" `
  "--dart-define=API_BASE_URL=http://localhost:8090" `
  "--dart-define=ALLOW_INSECURE_DEV_AUTH=true"

# Servir localmente:
npx serve -s build/web -l 4200

# O desplegar a Netlify:
netlify deploy --prod --site adorable-yeot-487979 --dir build/web
```

## Crear cuenta de chofer

1. Abrir el panel admin en `http://localhost:4200`
2. Iniciar sesión con `admin01`
3. Ir a **Choferes** → **Nuevo chofer**
4. Completar nombre y usuario
5. La contraseña temporal se muestra una vez — anotarla
6. El chofer inicia sesión en el APK y Keycloak le pide cambiarla

## Detener servicios

```powershell
# Parar sin eliminar datos:
docker compose stop

# Reanudar:
docker compose start

# ⚠️ NO usar esto (elimina todos los datos):
# docker compose down -v
```

## Repositorio

- **GitHub:** `https://github.com/JB-GM/Truck-on-Route-Escolar`
- **Rama principal:** `main`
- **Solo JB-GM aprueba y fusiona PRs**
- **Nunca trabajar directamente en `main`**
