# Verificación de la base · 2026-12-01

Ejecutado localmente con Flutter 3.47.2 y Dart 3.13.2:

- API: formato, dart analyze y 3 pruebas correctas.
- Android: formato, flutter analyze y prueba de widget correcta; APK debug compilado.
- Web: formato, flutter analyze y prueba de widget correcta; build web compilado.
- Docker: imagen API compilada; PostgreSQL, API, Keycloak y pgAdmin arrancados.
- GET http://localhost:8090/health: 200, status ok.
- GET http://localhost:8090/ready: 200, status ready con conexión PostgreSQL real.
- Discovery OIDC del realm truck: disponible en puerto 8091.
- Login pgAdmin: HTTP 200 en puerto 5090.
- Confirmadas bases truck y keycloak en PostgreSQL.

No se probó visualmente en navegador ni se instaló el APK en un teléfono.
No están implementados login en los clientes, validación JWT en API, mapas,
tablas/módulos de negocio, GPS, ETA, avisos o chat. No se han hecho pruebas de
integración de esas funciones. Los paquetes propuestos para ellas aún no se
han validado juntos. CI se ejecutará al subir el PR; consultar su estado real.

Actualización: comprobado CI remoto de la base (commit 70fe5a3): API y Flutter
mobile/admin finalizaron correctamente, incluyendo builds y artefactos.
Ejecución: https://github.com/JB-GM/Truck-on-Route-Escolar/actions/runs/46810777756
La revisión posterior de especificaciones solo modifica documentación/reglas;
se comprobaron enlaces locales y coherencia del reparto antes de subirla.

Los puertos 8090/8091/5090 evitan interferir con los servicios del proyecto anterior.
Los contenedores de esta prueba usan datos y contraseñas locales, nunca incluidos en Git.
