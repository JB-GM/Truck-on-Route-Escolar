param([string]$PublicHost='localhost')
$ErrorActionPreference='Continue'
Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/admin')
flutter pub get --enforce-lockfile
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
flutter run -d chrome --web-hostname $PublicHost --web-port 4200 "--dart-define=API_BASE_URL=http://${PublicHost}:8090" "--dart-define=KEYCLOAK_ISSUER=http://${PublicHost}:8091/realms/truck" --dart-define=ALLOW_INSECURE_DEV_AUTH=true
