# Tarea 5 · ciudadano B, ETA, avisos y chat · issue #6

Estado: implementación integrada en revisión; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de identidad y recorridos.

## Archivos propios

`apps/mobile/lib/features/notices/`, `features/contact/`, `features/chat/`;
`apps/admin/lib/features/chat/`; `api/lib/src/modules/communication/` y
`api/lib/src/modules/eta/`; migración `050_messages_notices_contact.sql`.
Coordinar router API, modelos de lectura y volumen privado de imágenes antes de editar.
Tarea 3 genera eventos de transición llamando al servicio de avisos; no insertar
otra implementación en operations. Tarea 4 invoca ETA al construir detalle público.

## Implementación

- ETA por punto usando distancia restante sobre ruta y velocidad AVG_SPEED_KMH=10.
  Devolver minutos redondeados arriba, null en pausa/sin GPS/antiguo/atendido/omitido.
  Función pura pequeña compartida desde API, sin servicio de tráfico externo.
- Lista de avisos por ruta y contacto municipal; teléfono/correo/WhatsApp abren
  la aplicación correspondiente con validación de URI. Sin formulario de reportes.
- Implementar GET /public/contact y PATCH /contact (administrador). Admin integra
  su formulario, no implementa otra API de contacto. Este módulo es dueño de la tabla.
- Avisos del servicio cada 60 segundos mientras pantalla visible. Aviso local
  dentro de app cuando ETA de punto seleccionado sea <=5 minutos, una vez por
  punto y servicio en esa sesión. No prometer notificaciones push en segundo plano.
- Chat privado por servicio entre chofer asignado y administrador. UI muestra
  emisor, texto/imagen y hora; refresca cada 60 segundos o al enviar. Sin grupos,
  estados de escritura, audio ni confirmación de lectura.
- Envío multipart text/image según contrato. Validar contenido real JPEG/PNG,
  máximo 5 MB y tamaño de carga total; nombres de archivo propios. Almacenar fuera
  de webroot, servir bytes solo mediante GET /images/{message_id} autenticado.
  Web descarga con header Authorization; no usar URL pública para Image.network.
- Mensajes se leen también al completar el servicio por sus participantes;
  no permitir nuevos mensajes en completed/cancelled. Subir imagen y mensaje en
  una sola operación; borrar archivo si falla guardar mensaje. No tabla de uploads.
- Mostrar "pendiente/error" al fallar envío, conservar borrador para reintento
  manual; nunca afirmar entrega sin 201. No cola offline ni reenvío automático.

## Criterios de aceptación

- [ ] ETA usa longitud real de segmentos y casos pausado/stale/atendido devuelven null.
- [ ] Aviso se ve sin login y el local de cercanía no se repite en la misma sesión.
- [ ] Contacto aún no configurado tiene estado vacío; enlaces funcionan sin exponer privados.
- [ ] Texto, imagen o ambos se envían y se conservan al reiniciar API/Docker.
- [ ] Anónimo 401 y chofer ajeno 403 al leer imágenes o chat; validación 413/415.
- [ ] Ninguna imagen, token ni ruta absoluta del disco aparece en Git o respuesta JSON.
- [ ] Pruebas API/Flutter, builds APK/web e integración con autores 1/3/4 documentadas.

No añadir Firebase, push, reportes ciudadanos ni otra base. Entregar componentes
de chat coordinados y PR para JB-GM; no fusionar cambios.
