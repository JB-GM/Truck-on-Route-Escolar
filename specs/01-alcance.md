# Alcance mínimo de la entrega completa

Para un municipio y alrededor de diez camiones. Cinco integrantes y tres días:
priorizar un recorrido completo demostrable. No multitenencia, pagos, estadísticas,
historial GPS, registro ciudadano, navegación giro a giro ni publicación en tiendas.

## Ciudadano · APK · sin cuenta

- Consultar rutas activas, camión y puntos de recolección en OpenStreetMap.
- Permitir GPS para encontrar rutas cercanas o buscar por nombre si se rechaza.
- Mostrar tramo recorrido gris, pendiente verde y llegada aproximada a los puntos.
- Leer avisos del servicio y contacto municipal: correo, teléfono y WhatsApp.
- Sin formulario de reportes ni chat ciudadano; reporta por esos contactos.

## Chofer · mismo APK · con cuenta

- Iniciar sesión en Keycloak y consultar su perfil y asignación.
- Ver ruta/puntos, iniciar, pausar, reanudar y finalizar recorrido.
- Enviar GPS cada minuto durante recorrido activo. Al pausar para descargar,
  conservar la última ubicación pública hasta reanudar.
- Marcar punto atendido o no atendido con motivo.
- Enviar mensajes de texto e imágenes al administrador. Si no tiene conexión,
  mostrar teléfono de contacto y estado sin conexión; no inventar sincronización.
- Cuentas creadas exclusivamente por el administrador.

## Administrador · web · con cuenta

- Administrar camiones y perfiles de chofer.
- Dibujar rutas fijas y puntos de recolección; guardarlos para reutilizar.
- Programar por día y asignar un camión y un chofer a cada recorrido.
- Consultar mapa, progreso y estado; ajustar ruta por incidente y avisar al chofer.
- Mensajes privados texto/imagen y avisos públicos del servicio.
- Editar datos de contacto del municipio.

## Demostración para aceptar el proyecto

1. Admin inicia sesión, crea chofer/camión/ruta con dos puntos y activa un recorrido.
2. Chofer inicia sesión, ve asignación e inicia; ciudadano ve camión sin sesión.
3. Mover GPS real o simulado documentado: avanza gris/verde y cambia ETA.
4. Chofer pausa: no se publica su traslado al lugar de descarga. Reanuda y continúa.
5. Texto e imagen llegan al admin; un aviso aparece al ciudadano.
6. Finaliza recorrido y deja de mostrarse como activo; reiniciar Docker conserva datos.
7. API rechaza acceso privado anónimo y acceso de chofer a administración.
8. Se entrega APK instalable, build web, API/DB ejecutables, README y PR por integrante.

La integración implementa estos flujos. La evidencia y las comprobaciones manuales
pendientes se registran en docs/VALIDACION_INTEGRACION.md; no confundir builds o
GPS simulado con una prueba completa en teléfono real.
