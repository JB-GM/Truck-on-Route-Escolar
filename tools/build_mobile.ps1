param([Parameter(Mandatory=$true)][string]$PublicHost)
$ErrorActionPreference='Continue'
# Misma dirección que start_local.ps1. Para teléfono real, IPv4 LAN del servidor.
if($PublicHost -eq 'localhost'){throw 'Usa una IP accesible desde el teléfono o 10.0.2.2 para emulador; localhost en Android apunta al teléfono.'}
Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/mobile')
flutter pub get --enforce-lockfile
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
flutter build apk --debug "--dart-define=API_BASE_URL=http://${PublicHost}:8090" "--dart-define=KEYCLOAK_ISSUER=http://${PublicHost}:8091/realms/truck" --dart-define=ALLOW_INSECURE_DEV_AUTH=true
exit $LASTEXITCODE
