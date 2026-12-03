# Evidencia de integración · 2026-12-03

Estado actualizado: #46/#47 fusionados en main; checks de #47 verificados verdes.
Plan de aceptación por integrante: docs/PLAN_CIERRE_EQUIPO.md.
No se declara aceptación total solo
por compilar. La aprobación y fusión corresponden exclusivamente a JB-GM.

## Verificado

- API: 220 pruebas correctas, incluyendo integración contra PostgreSQL real con
  esquemas aislados; formato y análisis sin problemas. JWT inválido/ausente, roles,
  acceso ajeno al chat/imágenes, perfil inactivo, conflictos simultáneos, rollback,
  transiciones, GPS, incidentes, contacto, avisos, cargas y contratos incluidos.
- Flutter móvil: 142 pruebas correctas. Panel: 87 pruebas correctas. Incluyen HTTP
  simulado de bearer/JSON/multipart, chat que conserva borrador ante fallo y reintenta,
  panel que conserva formulario ante 409 y recorrido que detiene GPS al pausar.
- Compilaciones APK debug y web correctas. El APK se instaló y abrió en un teléfono
  Android real; la consulta ciudadana leyó la API local y mostró ruta, puntos,
  progreso/leyenda y estado de ubicación antigua sin login.
- Docker real: migraciones 010,020,021,030,050 aplicadas; API reconstruida, PostgreSQL,
  Keycloak y pgAdmin iniciados. tools/start_local.ps1 ejecutado correctamente,
  también al repetirlo sobre datos existentes. No se borraron volúmenes.
- Flujo HTTP real con JWT de Keycloak: admin crea chofer/camión/ruta/servicio;
  chofer consulta asignación, inicia, publica coordenadas de prueba, pausa,
  administrador cambia tramo, reanuda, marca punto, completa y desactiva perfil.
- Texto/PNG enviados al chat real, imagen protegida descargada y comparada tras
  reiniciar la API: mensaje y bytes conservados. Sin archivos privados en Git.
- Navegador real: login PKCE, callback, /me administrador y lectura de catálogos.
  Alta de camión desde formulario web real confirmada en el catálogo persistido.
  Captura visual del panel de camiones inspeccionada. Caducidad de Keycloak devuelve
  al acceso; los fallos de red conservan errores/borradores en las pantallas.
- OpenAPI YAML y JSON coherentes, referencias resueltas e identificadores únicos.
  Se publica GET /openapi.json. Si se modifica YAML, ejecutar el exportador y tests.

## Comprobaciones manuales que cierran la aceptación

1. En el APK instalado, iniciar como chofer creado por admin y cambiar contraseña
   temporal en Keycloak. Confirmar perfil, camión/ruta y retorno de navegador.
2. En recorrido activo, aceptar GPS real, esperar más de un minuto y comprobar en
   la web la última posición. Pausar para descarga: no publicar traslado; reanudar,
   volver a la ruta y comprobar progreso conservador. Probar ocultar y volver a app.
3. Enviar fotografía real desde galería y texto; comprobar recepción en web y
   respuesta en móvil. Probar pérdida de red, reintento y contacto guardado.
4. Probar llamada/correo/WhatsApp abriendo las apps externas sin enviar reportes a
   números de prueba. Configurar antes los contactos reales del municipio.
5. Recorrer los ocho escenarios de specs/01-alcance en sesión conjunta del equipo.
   Una prueba con coordenadas sintéticas no acredita recorrido GPS físico.

El proyecto usa servidor local; no incluye hosting público ni publicación en tiendas.
El teléfono y la web necesitan llegar al mismo servidor. La dirección empleada en
esta verificación fue 192.168.14.51; cambia según la red. Reconstruir APK/web con la
IP real usando los scripts; mantener issuer, API_BASE_URL y WEB_ORIGIN coherentes.
Los artefactos CI usan TRUCK_PUBLIC_HOST o la IP de ejemplo documentada en README.

Se crearon registros ficticios locales de prueba; no son datos del municipio. La
cuenta chofer.demo y su contraseña temporal están únicamente en .local/CHOFER_DEMO.txt.
No compartir ese archivo. Elegir contraseña propia al entrar; no guardar passwords
ni tokens de usuarios en PostgreSQL ni en archivos versionados.

Se integra el componente de choferes del PR #46 (commit 1d711c0 de AnahiTrejoG)
en la rama de integración, preservando su autoría. Se resuelven los callbacks
de autenticación y se reutiliza ese componente en el panel real; no se fusiona
ningún PR en main ni se aprueba en nombre del coordinador.

Auditoría de cierre: lectura de main 2f0e10f, PR/CI, especificaciones y código.
No se ejecutó una nueva prueba física ni se volvieron a correr las 449 pruebas
en esta auditoría documental. Ver el plan para distinguir hallazgos por inspección
y verificaciones pendientes; no dar por resueltos los casos nuevos por el CI previo.
