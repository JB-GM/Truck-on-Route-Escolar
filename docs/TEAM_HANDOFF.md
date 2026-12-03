# Continuidad del equipo y agentes de IA

Estado actualizado: #46/#47 fusionados en main (base auditada 2f0e10f).
Pendientes y responsables: [PLAN_CIERRE_EQUIPO.md](PLAN_CIERRE_EQUIPO.md).
Los módulos existen; continuar con las correcciones/aceptación asignadas.

La entrega incluye API Dart en `api/`, PostgreSQL, Keycloak, APK en `apps/mobile/`
y panel Flutter web en `apps/admin/`. No crear otro backend ni otro esquema.

Leer README, CONTRIBUTING, ESTANDARES, specs/01-alcance, specs/02-contrato y la spec
del módulo. `api/openapi.yaml` es el contrato HTTP implementado; se sirve en
`GET /openapi.json`. Los nombres/campos SQL están en `api/migrations/`.

## Implementación integrada

- Administrador: login PKCE, camiones, choferes/cuentas Keycloak, rutas dibujadas
  con puntos, programación diaria, cancelación, monitoreo, pausa/desvío/reanudación,
  avisos, contacto y chat privado con texto/imágenes. `LiveAdminDashboard` usa API;
  `DEMO_ADMIN` y `DEMO_CATALOG` son previews explícitos y no deben usarse para entregar.
- Móvil: consulta ciudadana anónima, cercanía GPS/búsqueda manual, mapa gris/verde,
  ETA por punto, selección de aviso local de cercanía, avisos y contactos externos.
  `LiveDriverScreen` integra login, perfil, asignación, acciones, puntos, GPS y chat.
- API: todos esos módulos están implementados. Escrituras por `Database.write`,
  bloqueo transaccional común; JWT verificado y autorización por asignación.
  Imágenes privadas en volumen `chat_images`; bytes con Authorization.
- GPS: solo última posición, cada 60 s en primer plano y estado active. Pausa,
  finalización, cancelación, logout o app oculta descartan lecturas en curso.
  Sin cola offline ni ubicaciones de descarga. El teléfono municipal se conserva
  en memoria después de entrar para consultarlo si se pierde conexión.

## Lo que debe conservar cada integrante

1. Admin: mantener editor, programación y catálogos alineados con OpenAPI; no
   enviar contraseñas a la API de negocio ni secretos de servicio a Flutter.
2. Identidad: SDK PKCE compartido; roles administrador/chofer; sin registro público.
3. Operación: ID propio del punto de servicio; confirmar servidor antes de cambiar
   UI; revisar revision antes de reanudar después de incidente.
4. Mapa: path ordenado [longitude,latitude], avance 0..1, atribución OSM; no inferir
   avance desde distancia directa ni publicar información del conductor.
5. Comunicación: multipart text/image, JPEG/PNG hasta 5 MB; no Image.network a
   imagen privada; conservar borrador si falla el envío; aviso local con app abierta.

Todos parten de main después de la aprobación de JB-GM. Una rama/PR por cambio.
Solo JB-GM fusiona. Avisar en el issue antes de modificar archivos compartidos.
No atribuir las modificaciones de esta integración a otros integrantes.

## Verificación y límites

Consultar `docs/VALIDACION_INTEGRACION.md` para la evidencia exacta y lo pendiente.
Los tests con HTTP simulado prueban UI y control de errores; no reemplazan GPS,
permisos, cambio de contraseña ni aplicaciones externas en un teléfono real.
El servidor requiere estar encendido y accesible para la demostración conjunta.

La sección Choferes del panel real reutiliza features/drivers del aporte PR #46
de AnahiTrejoG. No volver a crear otro formulario/cliente para esa funcionalidad.
Los cambios notifican al panel para actualizar los choferes disponibles al programar.
