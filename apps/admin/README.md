# Administración web

Leer el README de la raíz y docs/ESTANDARES.md. Flutter web para administrador;
Keycloak e integración con API pendientes. Por defecto permanece la pantalla inicial.

## Primera entrega del catálogo de camiones (issue #2)

Desde esta carpeta:

```powershell
flutter pub get
flutter run -d chrome --web-port 4200 --dart-define=DEMO_CATALOG=true
```

El modo explícito de demostración permite listar, registrar, editar y activar/
desactivar camiones ficticios. Los datos se guardan **solo en memoria** y se pierden
al recargar. No es acceso administrativo autenticado ni guarda en PostgreSQL.
Sin DEMO_CATALOG=true no se abre el catálogo. No requiere credenciales ni Docker.

Prueba manual: registrar un nombre y matrícula, intentar duplicarla en minúsculas,
editar manteniendo matrícula, desactivar, cancelar una edición y recargar para ver
que se recuperan los ejemplos. Comprobar también ventana estrecha y navegación por teclado.

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --dart-define=DEMO_CATALOG=true
```

Al integrar autenticación, reemplazar la fuente ficticia por el servicio HTTP y
abrir esta pantalla únicamente tras verificar sesión/rol. No usar la bandera demo
como alternativa de autorización ni publicar endpoints de camiones sin JWT.
