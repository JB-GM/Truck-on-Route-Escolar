param([string]$PublicHost)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost -RequireConfiguredHost
$ready = Invoke-WebRequest -UseBasicParsing -TimeoutSec 15 -Uri "$($environment.ApiBaseUrl)/ready"
if ($ready.StatusCode -ne 200) { throw 'La API no está lista.' }
$oidc = Invoke-RestMethod -TimeoutSec 15 -Uri "$($environment.Issuer)/.well-known/openid-configuration"
if ($oidc.issuer -cne $environment.Issuer) { throw 'Issuer OIDC distinto al acordado.' }
$keys = Invoke-RestMethod -TimeoutSec 15 -Uri $oidc.jwks_uri
if (!$keys.keys.Count) { throw 'Keycloak no devuelve claves públicas.' }
$cors = Invoke-WebRequest -UseBasicParsing -TimeoutSec 15 -Method Options -Uri "$($environment.ApiBaseUrl)/api/v1/me" -Headers @{
 Origin = $environment.WebOrigin
 'Access-Control-Request-Method' = 'GET'
 'Access-Control-Request-Headers' = 'authorization'
}
if ($cors.Headers['Access-Control-Allow-Origin'] -cne $environment.WebOrigin) {
 throw 'El origen web no está autorizado por la API; vuelve a ejecutar start_local.ps1.'
}
$sha = & git -C (Split-Path $PSScriptRoot -Parent) rev-parse HEAD
if ($LASTEXITCODE -ne 0) { throw 'No se pudo identificar el commit local.' }
Write-Output "Commit local: $sha (no identifica automáticamente el build desplegado)."
Write-Output "API: $($environment.ApiBaseUrl)"
Write-Output "KEYCLOAK_ISSUER: $($environment.Issuer)"
Write-Output "WEB_ORIGIN: $($environment.WebOrigin)"
Write-Output 'OK: API lista, issuer OIDC, JWKS y CORS. Falta comprobar desde los dispositivos.'
