# Panel de Administración (Web)

## Descripción

Aplicación Flutter Web compilada como PWA (Progressive Web App) para administradores municipales.

## Acceso

| Entorno | URL |
|---------|-----|
| Local | `http://localhost:4200` |
| Producción (Netlify) | `https://adorable-yeot-487979.netlify.app` |

Credenciales: cuenta `administrador` creada en Keycloak (usuario: `admin01`).

## Funcionalidades

Secciones del menú lateral, en el orden en que aparecen:

| Sección | Descripción |
|---------|-------------|
| Resumen | Contadores de rutas, camiones, choferes y recorridos (en marcha, en pausa, programados) y lista del día |
| Rutas | Crear, editar y dibujar rutas con puntos de recolección; activar o desactivar |
| Camiones | Registrar, editar y desactivar camiones (nombre y matrícula) |
| Choferes | Crear, editar, desactivar y reactivar cuentas; contraseña temporal visible una vez |
| Programación | Asignar ruta + camión + chofer a una fecha; editar o cancelar recorridos |
| Monitoreo | Mapa del recorrido con avance y última posición; pausar por incidente, cambiar el tramo pendiente y reanudar |
| Mensajes | Chat admin ↔ chofer del recorrido elegido, con texto e imágenes |
| Avisos | Publicar avisos por ruta |
| Configuración | Contacto del municipio (nombre, correo, teléfono, WhatsApp) |

Los datos se recargan cada 60 s mientras la pestaña está visible; no es
transmisión en tiempo real.

## Estructura del código

```
apps/admin/
├── lib/
│   ├── core/           # Cliente HTTP (api_client.dart)
│   └── features/
│       ├── auth/       # PKCE login (web_pkce_client.dart)
│       ├── catalog/    # Rutas y camiones
│       ├── chat/       # Mensajería
│       ├── dashboard/  # Mapa en tiempo real
│       ├── drivers/    # Gestión de choferes
│       └── scheduling/ # Programación de servicios
└── web/
    ├── index.html      # Registra service worker, theme-color
    ├── manifest.json   # PWA manifest (iconos, colores, nombre)
    └── sw.js           # Service worker con Cache-First / Network-First
```

## PWA (Progressive Web App)

El panel es instalable como aplicación nativa desde Chrome.

| Característica | Detalle |
|----------------|---------|
| Service Worker | `sw.js` — Cache-First para assets, Network-First para API, Stale-While-Revalidate para HTML |
| Manifest | `manifest.json` — nombre, iconos 192/512 (maskable), `theme_color: #0A5726` |
| HTTPS | Desplegado en Netlify con dominio HTTPS |
| Instalable | Aparece el botón "Instalar" en Chrome |

## Compilación

```powershell
cd apps/admin
flutter build web --release `
  "--dart-define=KEYCLOAK_ISSUER=http://localhost:8091/realms/truck" `
  "--dart-define=API_BASE_URL=http://localhost:8090" `
  "--dart-define=ALLOW_INSECURE_DEV_AUTH=true"
```

El build queda en `apps/admin/build/web/`.

## Despliegue en Netlify

```powershell
netlify deploy --prod --site adorable-yeot-487979 --dir apps/admin/build/web
```

El archivo `_redirects` en el build redirige cualquier ruta a `index.html` para el routing SPA.

## Puntajes Lighthouse (en Netlify HTTPS)

| Categoría | Puntaje |
|-----------|---------|
| Performance | 78 |
| Accessibility | 100 |
| Best Practices | 81 |
| SEO | 91 |
