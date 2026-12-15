param([string]$PublicHost, [switch]$AdbReverse)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost -RequireConfiguredHost
$PublicHost = $environment.PublicHost
# Con -AdbReverse el túnel USB hace que localhost del teléfono apunte al PC.
if(-not $AdbReverse -and ($PublicHost -eq 'localhost' -or $PublicHost -match '^127\.')){throw 'Usa una IP accesible desde el teléfono o 10.0.2.2 para emulador; localhost en Android apunta al teléfono. Pasa -AdbReverse si usas adb reverse.'}
if($AdbReverse){
  $environment = [pscustomobject]@{
    PublicHost = 'localhost'
    ApiBaseUrl = 'http://localhost:8090'
    Issuer     = 'http://localhost:8091/realms/truck'
    WebOrigin  = $environment.WebOrigin
  }
}
Set-Location (Join-Path (Split-Path $PSScriptRoot -Parent) 'apps/mobile')
flutter pub get --enforce-lockfile
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
flutter build apk --release "--dart-define=API_BASE_URL=$($environment.ApiBaseUrl)" "--dart-define=KEYCLOAK_ISSUER=$($environment.Issuer)"
exit $LASTEXITCODE
