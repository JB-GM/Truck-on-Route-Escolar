# Pruebas y Calidad

## Estrategia de pruebas

El proyecto implementa tres niveles de pruebas:

| Nivel | Herramienta | Dónde |
|-------|------------|-------|
| Unitarias | `dart test` / `flutter test` | Lógica de negocio, repositorios |
| Integración | `dart test` con PostgreSQL real | API contra base de datos real |
| Funcionales | Manual / demo | Flujos completos end-to-end |

## Ejecución de pruebas

### API (Dart)
```powershell
cd api
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

### Panel Admin (Flutter Web)
```powershell
cd apps/admin
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

### App Móvil (Flutter Android)
```powershell
cd apps/mobile
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Pruebas de integración con PostgreSQL

Las pruebas de integración requieren una base de datos real. Se configuran con variables de entorno:

```env
TEST_DB_HOST=localhost
TEST_DB_PORT=5432
TEST_DB_NAME=truck
TEST_DB_USER=truck
TEST_DB_PASSWORD=<contraseña>
```

- Usan esquemas aislados y los eliminan al terminar.
- Sin `TEST_DB_HOST`, se informan como omitidas (no fallan).
- GitHub Actions inicia una base efímera y ejecuta estas pruebas en cada PR.

## Auditoría Lighthouse

Ejecutada sobre `https://adorable-yeot-487979.netlify.app`:

| Categoría | Puntaje |
|-----------|---------|
| **Performance** | 78 |
| **Accessibility** | 100 |
| **Best Practices** | 81 |
| **SEO** | 91 |

### Mejoras implementadas para Lighthouse
- Service worker (`sw.js`) con estrategias de caché avanzadas
- `manifest.json` con iconos maskable, `theme_color` y `display: standalone`
- `theme-color` meta tag en `index.html`
- Desplegado en HTTPS (Netlify)
- Redirect SPA para `/auth/callback`

## CI/CD (GitHub Actions)

Cada push y cada Pull Request ejecutan automáticamente:
1. `tools/test_environment.ps1` — configuración pública compartida
2. `dart format` — verificación de formato (API, admin y mobile)
3. `dart analyze` / `flutter analyze` — análisis estático
4. `dart test` — pruebas unitarias e integración de la API
5. `flutter test` — pruebas de admin y mobile
6. Compilación del panel web y de un APK debug

Si se modifica `api/openapi.yaml`, ejecutar `dart run tool/export_openapi.dart`
en `api/` para regenerar `openapi.json`; la prueba `openapi_test.dart` falla si
ambos archivos no coinciden.

No se puede fusionar un PR si el CI falla. Solo JB-GM aprueba y fusiona.

## Checklist antes de cada PR

- [ ] `dart format --output=none --set-exit-if-changed .` sin errores
- [ ] `dart analyze` sin warnings
- [ ] `dart test` pasa
- [ ] No se modifican migraciones ya aplicadas
- [ ] No se exponen secretos ni credenciales
- [ ] No se trabaja directamente en `main`
