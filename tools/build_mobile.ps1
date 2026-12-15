param(
  [string]$PublicHost,
  [switch]$AdbReverse,
  # URLs completas (para ngrok o produccion con HTTPS)
  [string]$KeycloakIssuer,
  [string]$ApiBaseUrl
)
$ErrorActionPreference = 'Stop'

if ($KeycloakIssuer -and $ApiBaseUrl) {
  # Modo URL directa: ngrok, Render u otro host HTTPS
  $issuer = $KeycloakIssuer
  $api    = $ApiBaseUrl
} else {
  . "$PSScriptRoot/environment.ps1"
  $environment = Get-TruckEnvironment -PublicHost $PublicHost -RequireConfiguredHost
  $PublicHost = $environment.PublicHost
  if (-not $AdbReverse -and ($PublicHost -eq 'localhost' -or $PublicHost -match '^127\.')) {
    throw 'Usa una IP accesible desde el telefono o 10.0.2.2 para emulador; localhost en Android apunta al telefono. Pasa -AdbReverse si usas adb reverse.'
  }
  if ($AdbReverse) {
    $issuer = 'http://localhost:8091/realms/truck'
    $api    = 'http://localhost:8090'
  } else {
    $issuer = $environment.Issuer
    $api    = $environment.ApiBaseUrl
  }
}

Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/mobile')
flutter pub get --enforce-lockfile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
flutter build apk --release "--dart-define=API_BASE_URL=$api" "--dart-define=KEYCLOAK_ISSUER=$issuer"
exit $LASTEXITCODE
