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

## Orden actual de integración

- JB-GM revisa el PR #47, que incluye el commit de choferes de AnahiTrejoG (#46).
  Ningún agente aprueba o fusiona PR. Después de aprobar, todos actualizan main.
- Cada integrante ejecuta el arranque común del README; no crea otra API ni cambia
  contratos o dependencias por su cuenta. La implementación integrada está en TEAM_HANDOFF.
- Ejecutar la demostración de specs/01-alcance y repartir sus fallos por módulo.
  Cada corrección va en una rama y PR propios, con pruebas y evidencia verificable.
- Ver VALIDACION_INTEGRACION para distinguir código probado y pasos físicos aún
  pendientes. El trabajo se atribuye a quien realmente lo realizó, sin repartir
  commits ni porcentajes artificialmente.

Revisiones técnicas opcionales en círculo: 2 revisa a 1, 3 a 2, 4 a 3, 5 a 4 y
1 a 5. La aprobación final siempre corresponde a JB-GM. Los cambios de contrato,
dependencias, compose o esquema se anuncian antes en su issue y requieren su acuerdo.
