# Truck on Route · proyecto escolar

Una app Android para consultar el paso del camión recolector y trabajar como chofer,
una web para el administrador y una API Dart con PostgreSQL.

**Estado: base inicial, no aplicación terminada.** Las dos apps muestran una pantalla
inicial. La API implementa únicamente `GET /health` y `GET /ready`; este último
comprueba PostgreSQL. Docker prepara PostgreSQL, Keycloak y pgAdmin. El inicio de
sesión, mapa y módulos de negocio se implementarán en los cinco issues del equipo.

## Leer antes de programar

**Personas y agentes de IA: comenzar por [INICIO_AGENTES.md](docs/INICIO_AGENTES.md).**
Incluye la especificación de cada integrante y la regla de aprobación exclusiva de JB-GM.

1. [Alcance y criterios de entrega](specs/01-alcance.md).
2. [Estándares y arquitectura](docs/ESTANDARES.md).
3. [Contrato de integración propuesto](specs/02-contrato.md).
4. [Reparto del trabajo y orden](docs/EQUIPO.md).
5. [Colaboración](CONTRIBUTING.md) e [instrucciones para IA](AGENTS.md).

## Requisitos comunes

- Flutter **3.47.2**, que incluye Dart **3.13.2**. No ejecutar `flutter upgrade`.
- Android Studio con SDK Android y JDK 17 para generar el APK.
- Git y Docker Desktop con contenedores Linux. Chrome para la web.
- VS Code: extensiones Dart y Flutter; Docker es opcional.

Se conservan los `pubspec.lock` y el wrapper Gradle. Instalar dependencias con
`pub get`; no actualizarlas por iniciativa individual.

## Inicio local (PowerShell)

Mientras el PR #1 esté abierto, clonar la base con:

```powershell
git clone -b chore/project-base https://github.com/JB-GM/Truck-on-Route-Escolar.git
cd Truck-on-Route-Escolar
```

Después de que JB-GM fusione la base, clonar sin `-b` y crear las ramas desde main.
Hasta entonces se puede leer y comprobar esta rama; no comenzar ramas de funciones
basadas en una base todavía sin aprobar. En la raíz del repositorio:

```powershell
cd api
dart pub get
dart run tool/create_env.dart
cd ..
docker compose up --build -d
Invoke-RestMethod http://localhost:8090/health
Invoke-RestMethod http://localhost:8090/ready
```

El generador crea `.env` local con contraseñas aleatorias; no sobrescribe archivos.
Consultar ese archivo localmente para acceder a Keycloak (`http://localhost:8091`,
usuario `admin`) y pgAdmin (`http://localhost:5090`, correo `admin@example.com`).
En pgAdmin registrar el servidor `postgres`, puerto `5432`, base `truck`, usuario
`truck`; utilizar `POSTGRES_PASSWORD` de `.env`. Keycloak usa otra base de datos
en el mismo contenedor PostgreSQL. No compartir `.env` ni capturas de contraseñas.

```powershell
cd apps/mobile
flutter pub get
flutter run
flutter build apk --debug
```

APK de desarrollo: `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`.
La firma de distribución se preparará al cerrar la entrega.

En otra terminal:

```powershell
cd apps/admin
flutter pub get
flutter run -d chrome --web-port 4200
flutter build web
```

La API usa `http://localhost:8090` en web, `http://10.0.2.2:8090` en el emulador
Android y la IP LAN del equipo en un teléfono físico. El login futuro usará también
una URL de Keycloak accesible desde el dispositivo. Ver `docs/ESTANDARES.md`.

`docker compose down` conserva los datos. No usar `down -v` salvo que se quiera
borrar la base local. Cada integrante tiene sus datos; GitHub comparte código.

## Carpetas

```text
api/                 API Dart: controladores → servicios → repositorios
apps/mobile/         Flutter Android: ciudadano y chofer
apps/admin/          Flutter web: administrador
infra/               Inicialización PostgreSQL y realm Keycloak sin cuentas
specs/               Alcance, contrato pendiente y modelo mínimo
docs/                Estándares, tareas y verificaciones
.github/             CI y plantillas de issue/PR
```

No copiar código ni secretos del repositorio anterior: esta es una base independiente.
