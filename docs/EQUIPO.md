# Cinco tareas y un orden común

Cada integrante implementa su pantalla, parte de API, pruebas y documentación.
Se mantiene el reparto solicitado: uno administración, dos chofer y dos ciudadano.
Asignar nombres reales en los issues; todos usan su propia cuenta GitHub.

**Coordinador y aprobador final: JB-GM.** Ningún agente fusiona cambios. Cada PR
se entrega para su revisión; CI verde y revisión de un compañero no autorizan merge.
Las especificaciones individuales y sus issues están en docs/INICIO_AGENTES.md.

1. **Tú · administrador web y catálogo.** Camiones, rutas dibujadas, puntos,
   programación/asignación y contacto municipal. API catálogo y migraciones propias.
   Coordinar contrato e integración; no cargar con toda la API del equipo.
2. **Chofer A · acceso y perfiles.** Middleware JWT Keycloak primero, /me, creación
   de chofer desde admin y sesión móvil/web. Integra openid_client web y fija los
   paquetes acordados verificando compatibilidad. Entrega pantalla/recurso para que admin lo integre.
3. **Chofer B · operación y seguimiento.** Ruta asignada, iniciar/pausar/reanudar/
   finalizar, GPS cada minuto, puntos atendidos y API de recorridos/posición.
4. **Ciudadano A · mapa y rutas.** Mapa móvil, GPS opcional/búsqueda manual, camiones,
   gris/verde y API pública de rutas. Integra también dibujo de mapa reutilizable
   con admin mediante contrato acordado; no edita su módulo sin coordinación.
5. **Ciudadano B · avisos, ETA y comunicación.** ETA por punto, avisos y contacto
   en móvil; API de avisos/chat/imágenes. Entrega componentes de chat para integrar
   en móvil chofer y web admin. Coordina esa integración con 1 y 3.

## Orden para no bloquearse

- **Base:** revisar/fusionar este PR, clonar main y comprobar Docker y ambos clientes.
- **Primero:** acordar JSON exactos y datos ficticios; tarea 2 prepara auth y
  migraciones mínimas mientras los demás avanzan en pantallas con datos de ejemplo.
  Los datos de ejemplo deben estar marcados; no confundirlos con integración real.
- **Después:** catálogo (1) → recorridos/posición (3) → consulta pública (4) y
  ETA/avisos/chat (5). Cada familia se integra al estar autenticación lista.
- **Cierre:** todos prueban la demostración completa de specs/01-alcance.md.

Día 1: base, contrato, login y catálogo. Día 2: recorrido y mapa, primera prueba de
punta a punta. Día 3: comunicación, pruebas, APK/web y correcciones. Es una meta
ajustada, no una garantía: si falta tiempo se simplifica UI antes de añadir extras.

Revisiones técnicas opcionales en círculo: 2 revisa a 1, 3 a 2, 4 a 3, 5 a 4 y
1 a 5. La aprobación final siempre corresponde a JB-GM. Los cambios de contrato,
dependencias, compose o esquema se anuncian antes en su issue y requieren su acuerdo.
