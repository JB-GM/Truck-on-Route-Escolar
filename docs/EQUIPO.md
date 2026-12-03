# Cinco tareas y un orden común

El reparto vigente y los pendientes concretos están en [PLAN_CIERRE_EQUIPO.md](PLAN_CIERRE_EQUIPO.md). No rehacer módulos ya integrados.

Responsables confirmados por sus PR y colaboradores de GitHub:

- **Tarea 1 · JB-GM · issue #2:** Administrador web e integración final. Ver [spec 10](../specs/10-admin.md).
- **Tarea 2 · AnahiTrejoG · issue #3:** Chofer A: acceso y perfiles. Ver [spec 20](../specs/20-identidad.md).
- **Tarea 3 · alelylira1-bit · issue #4:** Chofer B: recorrido y GPS. Ver [spec 30](../specs/30-recorridos.md).
- **Tarea 4 · SandraCrz09 · issue #5:** Ciudadano A: mapa y rutas públicas. Ver [spec 40](../specs/40-mapa.md).
- **Tarea 5 · oswaldoaguilar12 · issue #6:** Ciudadano B: ETA, avisos y chat. Ver [spec 50](../specs/50-comunicacion.md).

**Coordinador y aprobador final: JB-GM.** Solo él aprueba y fusiona PR.

## Orden actual de integración

- #46/#47 ya están fusionados en main. Todos actualizan main antes de abrir una nueva rama.
  #48 sigue en conflicto y lo atiende alelylira1-bit con revisión de JB-GM.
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
