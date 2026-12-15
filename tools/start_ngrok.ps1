param(
  [string]$NgrokDomain = 'bristle-abiding-excitable.ngrok-free.dev',
  [string]$ApiUrl      = 'https://tor-api.onrender.com'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

Write-Host '==> Levantando contenedores...'
Set-Location $root
docker compose up -d
if ($LASTEXITCODE -ne 0) { throw 'docker compose up fallo.' }

Write-Host "==> Abriendo tunel ngrok para Keycloak (puerto 8091 -> $NgrokDomain)..."
Start-Process ngrok -ArgumentList "http --url=$NgrokDomain 8091"

$keycloakBase = "https://$NgrokDomain"
Write-Host "==> Esperando Keycloak en $keycloakBase (puede tardar ~2 min la primera vez)..."
$ready = $false
for ($i = 0; $i -lt 90; $i++) {
  try {
    Invoke-RestMethod "$keycloakBase/realms/truck/.well-known/openid-configuration" | Out-Null
    $ready = $true; break
  } catch { Start-Sleep 2 }
}
if (-not $ready) { throw "Keycloak no respondio en $keycloakBase. Verifica ngrok y docker compose logs keycloak." }

$issuer = "$keycloakBase/realms/truck"
Write-Host "==> Actualizando KEYCLOAK_ISSUER en .env a $issuer"
$envPath = Join-Path $root '.env'
$lines = Get-Content $envPath
$found = $false
$updated = $lines | ForEach-Object {
  if ($_ -match '^#?\s*KEYCLOAK_ISSUER=') { $found = $true; "KEYCLOAK_ISSUER=$issuer" }
  else { $_ }
}
if (-not $found) { $updated += "KEYCLOAK_ISSUER=$issuer" }
$updated | Set-Content $envPath -Encoding UTF8

Write-Host '==> Reiniciando API con nuevo KEYCLOAK_ISSUER...'
docker compose up -d api
if ($LASTEXITCODE -ne 0) { throw 'No se pudo reiniciar la API.' }

for ($i = 0; $i -lt 30; $i++) {
  try { Invoke-RestMethod 'http://localhost:8090/health' | Out-Null; break } catch { Start-Sleep 1 }
}

Write-Host ""
Write-Host "=============================================="
Write-Host " Demo lista"
Write-Host "=============================================="
Write-Host " Keycloak : $keycloakBase"
Write-Host " API      : $ApiUrl"
Write-Host ""
Write-Host " Para compilar la APK:"
Write-Host "   .\tools\build_mobile.ps1 -KeycloakIssuer '$issuer' -ApiBaseUrl '$ApiUrl'"
Write-Host "=============================================="
