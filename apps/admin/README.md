# Administración web

Leer el README de la raíz y docs/ESTANDARES.md. Flutter web para administrador;
Keycloak e integración con API pendientes. Por defecto permanece la pantalla inicial.

## Panel visual completo

Desde apps/admin:

```powershell
flutter pub get
flutter run -d chrome --web-port 4200 --dart-define=DEMO_ADMIN=true
```

Incluye resumen operativo, rutas, camiones, choferes, programación, monitoreo,
mensajes, avisos y configuración, con menú lateral adaptable. El icono de cuenta
abre la vista de acceso por Keycloak. No se implementa formulario propio de contraseñas.

**Este modo es solo visual.** Navegar, buscar datos de ejemplo y abrir formularios
sirve para revisar el diseño. Guardar/enviar/login muestran "Función pendiente";
no cambian registros, autentican, contactan personas ni suben archivos. No hay
consultas a la API. Solo el fondo del mapa obtiene teselas OSM si hay internet;
posiciones, trazados, mensajes e identidades son ficticios y están identificados.

```powershell
flutter build web --dart-define=DEMO_ADMIN=true
```

No combinar flags: DEMO_ADMIN tiene prioridad sobre DEMO_CATALOG. Sin ambas
banderas se conserva el inicio de la base. Los catálogos anteriores se abren
con DEMO_CATALOG=true y conservan sus ediciones locales en memoria.

Especificación: specs/11-admin-visual.md. El código visual queda aislado en
features/dashboard/preview/. Para integración real, sustituir fixtures por servicios
del contrato y conectar permisos/acciones en sus tareas; no presentar el modo
preview como panel autenticado. No se cambiaron API, DB, paquetes ni móvil.

## Catálogos de demostración (issue #2)

Desde esta carpeta:

```powershell
flutter pub get
flutter run -d chrome --web-port 4200 --dart-define=DEMO_CATALOG=true
```

El modo explícito de demostración permite listar, registrar, editar y activar/
desactivar camiones ficticios. Los datos se guardan **solo en memoria** y se pierden
al recargar. No es acceso administrativo autenticado ni guarda en PostgreSQL.
Sin DEMO_CATALOG=true no se abre el catálogo. No requiere credenciales ni Docker.

También permite alternar entre Camiones y Rutas sin perder cambios de la sesión.
Rutas comienza vacío: selecciona **Nueva ruta**, nómbrala y pulsa cada giro en el
mapa para dibujar el trazado. No hay optimización ni ajuste automático a calles.
La vista inicial es un ejemplo en Ciudad de México; desplázate a tu municipio o
añade vértices usando latitud/longitud. Las teselas de OSM requieren internet.

Con al menos dos vértices, cambia a **Puntos de recolección** y pulsa cerca de un
vértice para nombrar su punto. También puedes abrir **Ver vértices y añadir puntos**
y usar su botón. Se ordenan automáticamente por recorrido. Toca un punto en la
lista para renombrarlo o usa Quitar para eliminarlo. Deshacer el último vértice
también quita su punto asociado. Para guardar exige al menos un punto de recolección.
Cancelar descarta el borrador y conserva la ruta anterior.

La disponibilidad de una ruta solo indica que podrá programarse en el futuro;
no activa un recorrido real ni publica camiones. No hay programación/seguimiento
integrados todavía. Mantener `flutter_map: 8.4.0` y `latlong2: 0.10.1`; consultar
docs/ESTANDARES.md antes de añadir otros paquetes. El enlace de atribución OSM
abre su copyright en una pestaña web usando el SDK Dart, sin otro paquete.

Prueba manual: registrar un nombre y matrícula, intentar duplicarla en minúsculas,
editar manteniendo matrícula, desactivar, cancelar una edición y recargar para ver
que se recuperan los ejemplos. Comprobar también ventana estrecha y navegación por teclado.

Prueba de rutas: dibujar dos o más vértices, añadir puntos en orden inverso,
guardar y volver a editar; confirmar orden, disponibilidad, cancelación y deshacer.
Recargar confirma que se vacían las rutas de demostración. Las pruebas automatizadas
del editor desactivan solo las teselas; conservan el mapa interactivo sin descargar OSM.

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --dart-define=DEMO_CATALOG=true
```

Al integrar autenticación, reemplazar la fuente ficticia por el servicio HTTP y
abrir esta pantalla únicamente tras verificar sesión/rol. No usar la bandera demo
como alternativa de autorización ni publicar endpoints de camiones sin JWT.

Al serializar para API, path será [longitude, latitude] y puntos contendrán
coordenadas/sequence según specs/02-contrato.md. Los modelos de demostración
usan LatLng y referencia al índice del vértice para impedir puntos fuera del trazado;
no son un contrato alternativo ni una implementación del cliente HTTP.
