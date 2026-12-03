# Tarea 2 · chofer A, acceso y perfiles · issue #3

Estado: implementación integrada en revisión; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Identidad implementada; completar aceptación física documentada.

## Archivos propios

`api/lib/src/modules/identity/`, middleware en `api/lib/src/core/auth.dart`,
`apps/mobile/lib/features/auth/` y `features/profile/`,
`apps/admin/lib/features/auth/` y formulario/servicio `features/drivers/`;
migración `010_drivers.sql`. Coordinar dependencias/pubspec.lock, router API,
main.dart y configuración de infra antes de editar. No modificar pantallas de mapa.

## Entregas pequeñas y en orden

1. Fijar paquetes acordados compatibles en ambos Flutter/API con sus lockfiles.
   Preparar HTTP/configuración común (`API_BASE_URL`, `KEYCLOAK_ISSUER`,
   `KEYCLOAK_CLIENT_ID` por dart-define, ninguno secreto), navegación y manejo
   común de errores. Preparar un comando sencillo para aplicar SQL numerado en
   orden y registrar migraciones; esquema de negocio según spec 03.
2. Verificar JWT por JWKS, firma, issuer configurado, aud truck-api, expiración
   y rol; /me. Middleware compartido sin duplicarlo por módulo. Ciudadano sigue
   accediendo sin token solo a endpoints públicos. CORS permite WEB_ORIGIN.
   Leer roles de realm_access.roles; no aceptar un rol enviado en header/JSON.
3. Login PKCE en móvil y web con callbacks documentados. Chofer: ruta asignada
   tras login; administrador: panel web. Una cuenta de rol incorrecto ve acceso
   denegado. Manejar expiración y logout, sin guardar contraseñas en clientes.
   En esta entrega conservar tokens solo en memoria de sesión; volver a iniciar
   al cerrar la app. No localStorage/SharedPreferences ni credenciales en logs.
4. Crear/editar/desactivar chofer desde web mediante API. Recurso Driver según
   contrato; no construir CRUD independiente ni registro público.

## Cuentas y configuración

Realm `truck`, roles `administrador`/`chofer`; clientes `truck-mobile` y
`truck-admin-web`. Crear manualmente primera cuenta en realm truck y asignar rol
administrador. La cuenta admin de master es solo para configurar Keycloak.
La API necesitará un cliente confidencial de servicio con permisos para gestionar
cuentas; secreto en .env/API, nunca Flutter. Documentar configuración sin exportar
usuarios reales ni secretos. Verificar audience administrativa de Keycloak 26.8.2.
Cliente de servicio: roles realm-management manage-users/view-users/query-users y
scope administrativo kc-admin-api, además de basic/roles. Validar contra instancia
real antes de dar por lista la creación. Clientes públicos mantienen basic para sub.

POST /drivers recibe username/name/phone. Servidor genera contraseña temporal
aleatoria de al menos 16 caracteres y crea usuario con rol chofer y cambio de
contraseña obligatorio al primer login Keycloak. Excepción al POST común:
respuesta 201 {driver: Driver, temporary_password: string}. Web la muestra una
sola vez al administrador para entregarla al chofer; no la persiste ni la registra.
No correo automático ni recuperación propia en esta entrega. Username existente: 409.
Si falla guardar perfil después de crear Keycloak, revertir la cuenta recién creada;
si no se puede, informar fallo sin secretos y documentar reparación manual.
Desactivar perfil desactiva identidad y debe impedir acceso operativo con tokens
anteriores; /me/operaciones verifican perfil activo además de JWT.

## Criterios de aceptación

- [ ] JWT ausente/manipulado/expirado/audience incorrecta produce 401.
- [ ] Chofer no puede administrar ni actuar por otro chofer: 403.
- [ ] Admin crea chofer, entrega credencial temporal y chofer cambia contraseña al entrar.
- [ ] Login web y móvil funcionan con issuer accesible; documentar prueba de dispositivo/emulador.
- [ ] No existe endpoint público de registro ni contraseña en DB/archivos/logs del negocio.
- [ ] Desactivar chofer bloquea operación, incluso con token todavía válido.
- [ ] Tests Dart/Flutter, builds y documentación de arranque; indicar lo no probado.

No implementar catálogo, recorridos ni chat. Entregar PR y esperar aprobación de JB-GM.

## Historial de preparación SDK

Este apartado describe una etapa anterior. Estado vigente: docs/TEAM_HANDOFF.md.

Se incorporan clientes SDK móvil/web y paquetes acordados sobre main actual.
Mantener el contrato de /me: Cuenta usa nombre y rol; no ampliar campos.
Chofer desactivado responde 403; login estándar Keycloak, sin formulario propio.
La integrante conecta auth/perfil y coordina navegación sin reemplazar el mapa.
Ver docs/ISSUE_3_CONTINUIDAD.md. No equivale a login real verificado ni cierra #3.

Verificación SDK: análisis sin problemas; 130 pruebas móvil y 59 admin correctas.
APK debug y compilación web del probe PKCE correctos. Login real, renovación y
logout con Keycloak en navegador/dispositivo pendientes de la integrante.
