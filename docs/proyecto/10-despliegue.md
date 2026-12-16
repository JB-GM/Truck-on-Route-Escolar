# Despliegue y Demo

## Entornos

| Componente | Local | Producción / Demo |
|------------|-------|-------------------|
| API | `http://localhost:8090` | Docker local (adb reverse para móvil) |
| Keycloak | `http://localhost:8091` | Docker local (adb reverse para móvil) |
| Panel web | `http://localhost:4200` | `https://adorable-yeot-487979.netlify.app` |
| Base de datos | PostgreSQL local | PostgreSQL local |
| App móvil | APK release instalado por USB | APK release instalado por USB |

## Despliegue en Netlify (Panel Web)

El panel web está desplegado en Netlify con HTTPS público.

**Sitio:** `https://adorable-yeot-487979.netlify.app`

Para re-desplegar:
```powershell
# Compilar
cd apps/admin
flutter build web --release `
  "--dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck" `
  "--dart-define=API_BASE_URL=http://localhost:8090" `
  "--dart-define=ALLOW_INSECURE_DEV_AUTH=true"

# Desplegar
netlify deploy --prod --site adorable-yeot-487979 --dir build/web
```

**Notas:**
- El archivo `_redirects` en `build/web/` asegura que `/auth/callback` no dé 404.
- El service worker `sw.js` hace la app instalable y funciona offline.
- Para que el login funcione desde Netlify, Docker debe estar corriendo en la misma laptop (Keycloak en localhost:8091).

## Demo con teléfono (USB/adb)

El teléfono accede a la API y Keycloak a través del cable USB mediante `adb reverse`.

```
Teléfono → USB → adb reverse → localhost:8090 (API)
Teléfono → USB → adb reverse → localhost:8091 (Keycloak)
```

**Script automático:**
```powershell
.\tools\start_demo.ps1
```

Este script:
1. Arranca Docker Compose
2. Espera que la API responda
3. Configura `adb reverse` en todos los dispositivos conectados
4. Lanza la app en el teléfono
5. Inicia el servidor web local en `localhost:4200`

**Manual (si el script no funciona):**
```powershell
docker compose up -d
adb reverse tcp:8090 tcp:8090
adb reverse tcp:8091 tcp:8091
adb install -r apps/mobile/build/app/outputs/flutter-apk/app-release.apk
```

> ⚠️ Los túneles `adb reverse` se pierden al desconectar el cable. Volver a ejecutar el script o los comandos manuales al reconectar.

## CI/CD (GitHub Actions)

El workflow en `.github/workflows/ci.yml` se ejecuta en cada push y en cada PR:
- `tools/test_environment.ps1` (configuración pública compartida)
- API: `dart format`, `dart analyze` y `dart test` (incluye pruebas de integración con PostgreSQL efímero)
- admin y mobile: `dart format`, `flutter analyze` y `flutter test`
- Compilación del panel web y de un APK debug como artefactos de prueba

## Infraestructura Keycloak

### Local (compose.yaml)
Usa `start-dev` — Quarkus augmentation en runtime (~2-3 min de arranque).

### Producción (infra/keycloak/Dockerfile)
Usa `start` con `kc.sh build --db=postgres` pre-compilado — arranca en ~67s.

```dockerfile
FROM quay.io/keycloak/keycloak:26.8.2
COPY truck-realm.json /opt/keycloak/data/import/truck-realm.json
RUN /opt/keycloak/bin/kc.sh build --db=postgres
CMD ["start", "--import-realm", "--proxy-headers=xforwarded", "--http-enabled=true", "--hostname-strict=false"]
```
