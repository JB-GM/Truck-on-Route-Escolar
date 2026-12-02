# Trabajo del equipo

Cada persona usa su cuenta GitHub y configura su nombre/correo Git. No compartir
credenciales ni atribuir a otra persona commits realizados con IA.

1. Leer docs/EQUIPO.md y tomar uno de los cinco issues con responsable.
2. Actualizar main con `git switch main` y `git pull --ff-only`.
3. Crear rama: `git switch -c feat/numero-descripcion`.
4. Escribir criterios y ajustar la spec/contrato si corresponde antes de programar.
5. Implementar una parte pequeña y ejecutar las verificaciones del módulo.
6. Commit descriptivo: `feat: ...`, `fix: ...`, `docs: ...` o `chore: ...`.
7. Push, abrir PR con `Closes #N`, explicar comportamiento y pruebas reales.
8. Pedir revisión a JB-GM. Solo el coordinador autoriza la integración después de
   revisar los cambios y sus verificaciones. Los agentes no fusionan PR ni activan auto-merge.

No hacer force push, compartir ramas ni subir todo al final. Integrar cambios
pequeños diariamente. No editar el módulo de otra persona sin avisar en el issue.
Las decisiones comunes se escriben en docs/ESTANDARES.md para que las IAs coincidan.

Kanban sencillo: Pendiente → En desarrollo → En revisión → Terminado. Reunión de
10 minutos al empezar y prueba conjunta al terminar cada día. Se recomienda
proteger main con aprobación del propietario del código y CI obligatorio si el plan
de GitHub lo permite. CODEOWNERS identifica a JB-GM; por sí solo no bloquea merges.

Mientras el PR de esta base esté abierto, clonar su rama `chore/project-base`.
Comenzar tareas después de revisar y fusionar la base; entonces todos parten de main.
