param([string]$PublicHost)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost -RequireConfiguredHost
$PublicHost = $environment.PublicHost
# Misma dirección que start_local.ps1. Para teléfono real, IPv4 LAN del servidor.
if($PublicHost -eq 'localhost' -or $PublicHost -match '^127\.'){throw 'Usa una IP accesible desde el teléfono o 10.0.2.2 para emulador; localhost en Android apunta al teléfono.'}
Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/mobile')
flutter pub get --enforce-lockfile
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
flutter build apk --debug "--dart-define=API_BASE_URL=$($environment.ApiBaseUrl)" "--dart-define=KEYCLOAK_ISSUER=$($environment.Issuer)" --dart-define=ALLOW_INSECURE_DEV_AUTH=true
exit $LASTEXITCODE
