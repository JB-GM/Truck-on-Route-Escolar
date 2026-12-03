# Tarea 5 · ciudadano B, ETA, avisos y chat · issue #6

## Pendientes asignados para el cierre · 2026-12-03

Responsable: **oswaldoaguilar12**. Tarea 5, issue **#6**.
Base revisada: `origin/main` en `2f0e10f`, con #46/#47 fusionados.
Estado: implementación integrada; cierre y aceptación pendientes. No volver a empezar el módulo.

### Ya implementado

ETA en servidor, avisos/contacto públicos y editables, chat real texto/imagen e imágenes autenticadas ya existen. Se probó PNG sintético y persistencia al reiniciar API; galería real y apps externas siguen sin evidencia completa. No rehacer API/tabla de mensajes ni usar el chat demo para la entrega.

### Archivos de trabajo

apps/mobile/lib/features/chat/connected_chat.dart y su equivalente en apps/admin; features/notices/, features/contact/; api/lib/src/modules/communication/ y eta/. citizen_map_screen.dart se coordina con Sandra.

### Trabajo pendiente (en orden)

- [ ] **C1 · P1 · Evitar pérdida de texto durante envío lento.** Inspección: _send envía el texto actual y, al recibir éxito, hace _draft.clear(); el TextField sigue editable durante _sending. Añadir regresión: enviar A, escribir B mientras la petición está pendiente y resolver 201; B no debe perderse. Deshabilitar el editor durante envío o limpiar solo el contenido efectivamente enviado. Resolverlo igual en ambos ConnectedChat; conservar borrador ante error y no afirmar entrega sin confirmación HTTP.

- [ ] **C2 · P1 · Aceptar galería y conversación entre dispositivos.** Tras I1, enviar texto/foto real desde Android y responder desde web; probar solo texto, solo imagen, ambos, fallo de conexión/reintento y servicio cerrado de solo lectura. Confirmar 5 MB/PNG/JPEG y errores 413/415; verificar que lectura requiere participante y que reiniciar conserva archivo/mensaje. No subir fotos privadas a Git ni convertir GET /images en URL pública.

- [ ] **C3 · P1 · Aceptar ETA y aviso único con visibilidad.** Punto elegido: ETA <=5 min muestra aviso una vez por servicio/punto en sesión; pausa/sin GPS/antiguo/atendido/omitido no avisan. Revisar _checkAlert: controla _covered, pero no el estado visible de la app antes de shouldAlert. Probar respuesta en vuelo al ocultar/volver: no marcar aviso como mostrado si no fue visible. Coordinar la corrección de citizen_map_screen.dart con Sandra; no crear otro tracker ni push.

- [ ] **C4 · P1 · Aceptar contacto y avisos públicos.** Con datos configurados por JB-GM: publicar aviso por ruta y comprobarlo sin login; probar teléfono/correo/WhatsApp abriendo las apps adecuadas, estado sin configurar y contactos inválidos. Con Alely, comprobar contacto conservado sin conexión. No llamar ni enviar mensajes a números de demostración; no agregar formulario de reportes ciudadano.

### Dependencias y coordinación

C1 puede empezar ahora. C2 depende de I1/A3 y un servicio asignado; C3 físico depende de R2 y se coordina con M3; C4 requiere contacto acordado con JB-GM. Este integrante mantiene las dos copias del chat juntas.

### Entrega y condición de cierre

Crear una rama propia desde main actualizado, por ejemplo `fix/6-cierre-comunicacion`. Leer `docs/PLAN_CIERRE_EQUIPO.md` antes de editar. Cada corrección debe incluir reproducción, prueba y evidencia real; si un caso funciona, documentarlo sin fabricar cambios. Entregar informe `docs/evidencias/tarea-5.md` con commit, dispositivo/entorno, pasos, resultado observado y pendientes; no incluir contraseñas, tokens, fotos privadas ni coordenadas personales.

Ejecutar análisis/pruebas de cada módulo modificado; si se modifica API, probar con PostgreSQL cuando corresponda y mantener YAML/JSON coherentes. Build web o APK según el cambio. PR con `Refs #6`; no usar `Closes` mientras queden criterios pendientes. Solo JB-GM acepta la evidencia y cierra el issue/fusiona.

---


Estado: implementación integrada en main; aceptación de cierre pendiente; ver docs/VALIDACION_INTEGRACION.md. Aprobador: JB-GM. Depende de identidad y recorridos.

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
