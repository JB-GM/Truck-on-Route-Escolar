# API Dart

Monolito modular: identidad, catálogo/programación, recorridos/GPS, consulta pública
con ETA y comunicación (contacto, avisos y chat). Controlador HTTP, servicio y repositorio.

Arranque recomendado: desde la raíz `tools/start_local.ps1`, según README principal.
No crear tablas manualmente: el aplicador usa api/migrations y schema_migrations.
No modificar SQL aplicado; agregar una migración numerada.

Contrato implementado: openapi.yaml. Tras editarlo, ejecutar
`dart run tool/export_openapi.dart` y conservar openapi.json. El servidor sirve
GET /openapi.json y la prueba verifica que ambos documentos coincidan.
Docker copia ese JSON junto al ejecutable; native `dart run bin/server.dart`
se ejecuta desde api/ para encontrar openapi.json.

JWT Keycloak: issuer configurado, audiencia truck-api, roles administrador/chofer;
propiedad y perfil activo comprobados en cada operación privada. Sin configuración
los módulos privados quedan apagados (404), nunca públicos. Cliente de servicio
solo en .env de API; contraseñas exclusivamente en Keycloak.

Imágenes JPEG/PNG hasta 5 MB, volumen privado chat_images. GET /images/{id}
requiere Authorization de un participante. No publicar archivos ni rutas físicas.
Database.write serializa las escrituras y ejecuta cada operación en transacción.

Checks: dart format --output=none --set-exit-if-changed ., dart analyze, dart test.
Las pruebas SQL usan TEST_DB_HOST/PORT/NAME/USER/PASSWORD y esquemas aislados;
GitHub Actions prepara PostgreSQL efímero. Sin TEST_DB_HOST se omiten expresamente.
