# Tarea 2 · chofer A, acceso y perfiles · issue #3

## Pendientes asignados para el cierre · 2026-12-03

Responsable: **AnahiTrejoG**. Tarea 2, issue **#3**.
Base revisada: `origin/main` en `2f0e10f`, con #46/#47 fusionados.
Estado: implementación integrada; cierre y aceptación pendientes. No volver a empezar el módulo.

### Ya implementado

JWT/JWKS, /me, gestión de choferes en Keycloak y PostgreSQL, SDK PKCE y DriversScreen están integrados. Los PR #43/#44/#46 ya se fusionaron; el panel real reutiliza su componente. El acceso web fue probado; falta registrar la aceptación completa en Android. No crear otro login, registro o CRUD de choferes.

### Archivos de trabajo

apps/mobile/lib/features/auth/ y sección de acceso/perfil de features/driver/live_driver_screen.dart; apps/admin/lib/features/auth/, features/drivers/; infra/keycloak/ y tools/configure_local.ps1 solo si se reproduce un fallo de configuración.

### Trabajo pendiente (en orden)

- [ ] **I1 · P1 · Validar el primer acceso real del chofer.** Desde el panel, crear cuenta, entregar contraseña temporal de forma privada, entrar en Android, cambiar contraseña en Keycloak y volver al APK con perfil/asignación correctos. Probar cancelación del navegador, logout y volver a entrar. Revisar el cambio de cuenta tras entrar por error con administrador: _login limpia sesión local en ese caso, pero debe comprobarse que el SSO del navegador no deje al usuario atrapado. Tratarlo como riesgo por inspección hasta reproducirlo.

- [ ] **I2 · P1 · Aceptar expiración y fallos del proveedor.** Probar renovación con token vencido, sesión invalidada y pérdida de red durante acceso/renovación. Mostrar error recuperable o pedir nuevo login según corresponda; no persistir tokens/contraseñas ni sustituir PKCE por formulario propio. Mantener el acceso ciudadano anónimo.

- [ ] **I3 · P1 · Aceptar perfiles y desactivación de extremo a extremo.** Crear, editar, desactivar y reactivar desde la web real. Con la sesión del chofer ya abierta, comprobar bloqueo de /me, asignación y operaciones aun con JWT anterior. Con Alely, confirmar que el APK detiene su operación y permite volver a entrar después de reactivar. Registrar evidencia sin contraseñas ni tokens.

### Dependencias y coordinación

Coordinar con A3 antes de probar desde teléfono. I1 desbloquea las pruebas físicas R2/M2/C2. Anahi edita acceso/perfil de live_driver_screen.dart antes que Alely edite GPS en ese mismo archivo; no trabajar simultáneamente sin acordar el orden.

### Entrega y condición de cierre

Crear una rama propia desde main actualizado, por ejemplo `fix/3-aceptacion-acceso`. Leer `docs/PLAN_CIERRE_EQUIPO.md` antes de editar. Cada corrección debe incluir reproducción, prueba y evidencia real; si un caso funciona, documentarlo sin fabricar cambios. Entregar informe `docs/evidencias/tarea-2.md` con commit, dispositivo/entorno, pasos, resultado observado y pendientes; no incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar análisis/pruebas de cada módulo modificado; si se modifica API, probar con PostgreSQL cuando corresponda y mantener YAML/JSON coherentes. Build web o APK según el cambio. PR con `Refs #3`; no usar `Closes` mientras queden criterios pendientes. Solo JB-GM acepta la evidencia y cierra el issue/fusiona.

---


Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Identidad implementada; completar aceptación física documentada.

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
