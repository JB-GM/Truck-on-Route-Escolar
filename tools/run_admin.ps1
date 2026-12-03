param([string]$PublicHost)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost -RequireConfiguredHost
$PublicHost = $environment.PublicHost
Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/admin')
flutter pub get --enforce-lockfile
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
flutter run -d chrome --web-hostname $PublicHost --web-port 4200 "--dart-define=API_BASE_URL=$($environment.ApiBaseUrl)" "--dart-define=KEYCLOAK_ISSUER=$($environment.Issuer)" --dart-define=ALLOW_INSECURE_DEV_AUTH=true
