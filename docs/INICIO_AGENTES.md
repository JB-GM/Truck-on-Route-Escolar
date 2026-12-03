# Punto de entrada para el equipo y sus agentes

> Estado actualizado: consultar docs/TEAM_HANDOFF.md y docs/VALIDACION_INTEGRACION.md.
> La API y las conexiones Flutter ya están implementadas en la integración final.
> Paquetes acordados añadidos: API image 4.13.1/mime 2.0.0; Flutter url_launcher
> 6.3.3 en ambas apps. Mantener los lockfiles y no duplicar clientes/backends.


## Qué estamos construyendo

Proyecto escolar de un municipio: APK ciudadano/chofer, web administradora,
API Dart y PostgreSQL. Cinco personas. Mantenerlo sencillo y centrado en la
demostración de specs/01-alcance.md. El ciudadano no tiene cuenta; chofer y admin
usan Keycloak. No crear otra app, API, base de negocio ni repositorio por persona.

**Estado actual:** API y base de datos implementadas; APK y panel conectados.
La integración final #47 y el aporte de choferes #46 ya están fusionados en main,
con autoría conservada. Leer PLAN_CIERRE_EQUIPO.md y el bloque de pendientes de la spec propia. No crear otra API ni rehacer pantallas existentes.
Consultar docs/TEAM_HANDOFF.md y docs/VALIDACION_INTEGRACION.md para las pruebas
realizadas y la aceptación física pendiente. Solo JB-GM fusiona en main.

## Lectura obligatoria, en este orden

1. README.md, AGENTS.md y docs/TEAM_HANDOFF.md: arranque, estado e instrucciones.
2. specs/01-alcance.md y docs/ESTANDARES.md: producto mínimo y tecnologías.
3. specs/02-contrato.md y specs/03-datos.md: JSON, permisos y datos comunes.
4. CONTRIBUTING.md y docs/EQUIPO.md: flujo y dependencias entre integrantes.
5. La especificación individual y su issue (lista siguiente).

## Elegir una sola tarea

- **Tú / administrador:** [issue #2](https://github.com/JB-GM/Truck-on-Route-Escolar/issues/2), [spec 10](../specs/10-admin.md).
- **Chofer A:** [issue #3](https://github.com/JB-GM/Truck-on-Route-Escolar/issues/3), [spec 20](../specs/20-identidad.md).
- **Chofer B:** [issue #4](https://github.com/JB-GM/Truck-on-Route-Escolar/issues/4), [spec 30](../specs/30-recorridos.md).
- **Ciudadano A:** [issue #5](https://github.com/JB-GM/Truck-on-Route-Escolar/issues/5), [spec 40](../specs/40-mapa.md).
- **Ciudadano B:** [issue #6](https://github.com/JB-GM/Truck-on-Route-Escolar/issues/6), [spec 50](../specs/50-comunicacion.md).

Los números 10–50 son especificaciones, no números de issue. Cada integrante
completa código, pruebas y documentación de su parte. Subdividir su issue en PR
pequeños; no intentar implementar toda la aplicación en uno.

## Antes de generar código

- Confirmar tarea y rama. No editar main ni usar la rama de otro integrante.
- Leer estado real y PR fusionados: una especificación no prueba implementación.
- Escribir en el issue qué criterio se resolverá y qué archivos compartidos cambia.
- Si falta una dependencia, avanzar solo en UI con datos ficticios identificados o
  pruebas. No inventar un endpoint alternativo ni habilitar escritura pública.
- Respetar propiedad de carpetas. API app/router, migraciones, dependencias,
  compose y main.dart se coordinan antes de editarlos.
- JSON de specs/02-contrato.md es el acuerdo. Ampliarlo requiere aprobación de
  JB-GM antes de cambiar clientes o servidor. OpenAPI solo refleja código probado.

## Orden actual para continuar

1. Actualizar main (integración #47 ya fusionada), leer el plan de cierre y crear rama propia.
2. Ejecutar tools/start_local.ps1 según README y comprobar la IP común del servidor.
3. Leer el módulo ya implementado y su spec; corregir un criterio concreto que
   falle durante la aceptación, sin sustituirlo por datos ficticios ni otra API.
4. Probar el escenario afectado y los checks del módulo; abrir PR para JB-GM.
5. Ejecutar juntos los ocho escenarios de specs/01-alcance y registrar evidencia.

## Cómo entregar trabajo

Abrir PR hacia main con issue, criterios cumplidos, comandos y resultados reales,
archivos compartidos afectados, pasos de prueba y limitaciones. Avisar a JB-GM.
**Solo JB-GM aprueba la integración. Ningún agente fusiona, activa auto-merge ni
aprueba en su nombre.** Las revisiones de compañeros son recomendaciones.
No bloquear una tarea con preguntas sobre decisiones ya escritas. Si aparece una
decisión nueva que cambia el contrato o alcance, proponerla en el issue y avanzar
en lo que no dependa de ella hasta que el coordinador la resuelva.

## Mensaje que cada integrante puede dar a su IA

> Trabajaremos en Truck-on-Route-Escolar. Lee AGENTS.md y docs/INICIO_AGENTES.md,
> después todos los documentos obligatorios y la spec de mi tarea. Mi tarea es
> [administrador / chofer A / chofer B / ciudadano A / ciudadano B], issue #[número].
> Confirma el estado del código y las dependencias; implementa un criterio pequeño
> en una rama propia, prueba y abre un PR. Respeta el contrato y no cambies módulos
> ajenos sin coordinarlo. JB-GM revisa y aprueba todos los cambios; no fusiones PR.

## Integración reciente de administración

Tareas 2 y 3: leer [ADMIN_API_HANDOFF.md](ADMIN_API_HANDOFF.md) antes de integrar
perfiles, asignaciones y GPS. Contiene las operaciones reales y el bloqueo común.
