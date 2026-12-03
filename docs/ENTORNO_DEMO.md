# Entorno común de demostración

Responsable: JB-GM, issue #2 / A3. Base común: `67b278c4eed0485483e2845db31e5fa1c5f8db6a`
(main con #49). Las correcciones posteriores se prueban identificando su SHA en cada informe.
Fecha de comprobación: 2026-12-03. Red actual del servidor: `192.168.14.51`.
Esta dirección es local: fuera de esa red no permite acceder al proyecto.

- API_BASE_URL: `http://192.168.14.51:8090`
- KEYCLOAK_ISSUER: `http://192.168.14.51:8091/realms/truck`
- WEB_ORIGIN / panel: `http://192.168.14.51:4200`
- pgAdmin del servidor: `http://192.168.14.51:5090` (solo inspección autorizada).

No copiar .env entre integrantes. En la demostración se usan los contenedores y datos
del servidor; cada integrante puede mantener Docker propio para desarrollo independiente.
API/Keycloak/panel deben estar accesibles en la misma red; localhost del teléfono no es el servidor.

## Servidor del coordinador

```powershell
.\tools\start_local.ps1 -PublicHost 192.168.14.51
.\tools\check_environment.ps1
# Otra terminal en el mismo servidor:
.\tools\run_admin.ps1
# Para generar el APK con el host guardado:
.\tools\build_mobile.ps1
```

Arranque/configuración/web/APK resuelven el parámetro explícito o el host guardado en
KEYCLOAK_ISSUER de .env. Sin configuración previa, el entorno local usa localhost;
el APK exige una dirección accesible. Las URLs públicas se calculan juntas, sin
incluir secretos en Flutter. Si un parámetro contradice el issuer/CORS configurado,
web/APK fallan antes de compilar. Los puertos admitidos son 8090/8091/4200.

## Otro integrante

Desde su clonación actualizada y sin .env del servidor:

```powershell
.\tools\check_environment.ps1 -PublicHost 192.168.14.51
.\tools\build_mobile.ps1 -PublicHost 192.168.14.51
```

Abrir el panel del servidor en el navegador. No ejecutar run_admin.ps1 en otra PC
intentando enlazar su servidor Flutter a la IP de la computadora del coordinador.
Las cuentas de chofer se crean desde el panel; las credenciales nunca se publican.

Si cambia la IP: actualizar este acuerdo, ejecutar start_local con la nueva dirección,
volver a verificar y regenerar APK/web con ese host. Los binarios anteriores conservan
su dirección anterior. TRUCK_PUBLIC_HOST quedó configurada en GitHub como `192.168.14.51` para los
artefactos CI. Cambiar también esa variable al cambiar de red; el workflow existente
usa una IP de ejemplo si se elimina. Los artefactos anteriores deben recompilarse.

## Qué valida la comprobación

`check_environment.ps1` solo lee: disponibilidad de /ready (incluye PostgreSQL),
issuer del discovery OIDC, claves públicas y preflight CORS con Authorization.
Imprime el SHA de la clonación local, que no prueba por sí solo qué build corre en Docker.
No demuestra login de usuario, GPS, acceso desde otro dispositivo ni aceptación total.
Las pruebas aisladas de configuración se ejecutan con tools/test_environment.ps1 y en CI.
