# Guion de demostración · Truck on Route

Pasos para una demostración completa del sistema. Duración estimada: 15 minutos.
La computadora con Docker actúa como servidor; los teléfonos y el panel se conectan
a su IP LAN. No compartir `.env`, tokens ni credenciales durante la demo.

## 1. Preparar el servidor (una vez)

```powershell
# En la computadora con Docker Desktop:
.\tools\start_local.ps1 -PublicHost 192.168.X.X   # sustituir por IP LAN real

# Cargar datos de demo (camiones, rutas, contacto, avisos):
.\tools\seed_demo.ps1 -PublicHost 192.168.X.X
```

Credenciales del panel: `.local/ACCESS.txt` (no mostrar en pantalla).

## 2. Abrir el panel de administración

```powershell
.\tools\run_admin.ps1 -PublicHost 192.168.X.X
```

Abrir en Chrome: `http://192.168.X.X:4200`

## 3. Flujo completo en 8 pasos

### Paso 1 · Admin entra al panel
- Pantalla de inicio → **Continuar con Keycloak**
- Ingresar credenciales de administrador (de `.local/ACCESS.txt`)
- Se muestra el dashboard con rutas, servicios y contadores

### Paso 2 · Verificar catálogo cargado
- Menú → **Camiones** → ver TOR-001 y TOR-002
- Menú → **Rutas** → ver Ruta Norte y Ruta Sur con 3 puntos cada una

### Paso 3 · Crear chofer desde el panel
- Menú → **Choferes** → botón **Nuevo chofer**
- Nombre: `Chofer Demo`, usuario: `chofer.demo`, teléfono: `555-0001`
- **Guardar** → se muestra la contraseña temporal **UNA SOLA VEZ** → anotar

### Paso 4 · Programar el recorrido de hoy
- Menú → **Programación** → **Nueva programación**
- Ruta: Ruta Norte, Camión: TOR-001, Chofer: Chofer Demo, Fecha: hoy
- **Programar** → aparece en la lista con estado "Programado"

### Paso 5 · Chofer entra desde el APK
- Instalar APK: `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`
  (compilado con `.\tools\build_mobile.ps1 -PublicHost 192.168.X.X`)
- **Acceso para choferes** → Keycloak pide usuario y contraseña temporal
- Keycloak obliga a cambiar la contraseña → el chofer establece la suya
- App muestra: nombre, fecha y estado **Programado** con la ruta asignada

### Paso 6 · Recorrido en vivo
- Chofer toca **Iniciar** → acepta permiso de GPS
- Estado cambia a **En recorrido**; el panel ve el camión en el mapa
- Ciudadano abre la app → **Consulta ciudadana** → selecciona Ruta Norte
  → ve el mapa OSM con el camión y el tramo verde/gris
- Chofer toca el primer punto → **Atendido** ✓
- Panel ve el avance en tiempo real

### Paso 7 · Chat y avisos
- Chofer abre **Mensajes** → escribe "Llegando al punto 2"
- Panel → **Mensajes** → ve el mensaje y responde
- Panel → **Avisos** → publicar aviso sobre Ruta Norte
- App ciudadana → **Avisos** → ve el mensaje publicado

### Paso 8 · Pausa, desvío y finalización
- Panel → botón **Pausar** → estado cambia a "En pausa"
- Panel → **Editor de desvío** → ajustar tramo pendiente → **Guardar**
- Chofer → **Reanudar** → continúa desde el nuevo tramo
- Chofer toca **Finalizar** → recorrido completo; mapa ciudadano queda sin camión activo

## 4. Verificar antes de la presentación

```powershell
# Servicios corriendo:
docker compose ps

# API lista:
Invoke-RestMethod http://192.168.X.X:8090/health

# Keycloak listo:
Invoke-RestMethod http://192.168.X.X:8091/realms/truck/.well-known/openid-configuration | Select-Object issuer
```

## 5. Referencia rápida de puertos

| Servicio | Puerto |
|----------|--------|
| API | 8090 |
| Keycloak | 8091 |
| Panel web | 4200 |
| pgAdmin | 5090 |

## Notas

- Si el GPS no conecta, verificar que el teléfono esté en la misma red WiFi que el servidor.
- Si el token de acceso expira, el chofer ve "No se pudo renovar el acceso" y solo
  necesita tocar Reintentar con red disponible.
- No usar `docker compose down -v`: elimina los datos. Usar `docker compose stop`
  para pausar y `docker compose start` para retomar.
