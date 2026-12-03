$ErrorActionPreference = 'Stop'
# Pruebas aisladas: no leen ni modifican el .env real, ni arrancan Docker.
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('truck-env-' + [guid]::NewGuid().ToString('N'))
$tools = Join-Path $fixture 'tools'
New-Item -ItemType Directory -Path $tools -Force | Out-Null
$helper = Join-Path $tools 'environment.ps1'
$envFile = Join-Path $fixture '.env'
Copy-Item -LiteralPath "$PSScriptRoot/environment.ps1" -Destination $helper
try {
 . $helper
 if ((Get-TruckEnvironment).PublicHost -ne 'localhost') { throw 'Falla entorno inicial.' }
 $hostName = '192.168.1.50'
 [IO.File]::WriteAllText($envFile, "API_PORT=8090`nKEYCLOAK_PORT=8091`nKEYCLOAK_ISSUER=http://${hostName}:8091/realms/truck`nWEB_ORIGIN=http://${hostName}:4200`nSECRET=no-exportar`n")
 $before = [IO.File]::ReadAllText($envFile)
 $result = Get-TruckEnvironment -RequireConfiguredHost
 if ($result.PublicHost -ne $hostName -or $result.ApiBaseUrl -ne "http://${hostName}:8090" -or $result.PSObject.Properties.Name -contains 'SECRET') { throw 'Falla host guardado.' }
 if ((Get-TruckEnvironment -PublicHost 'servidor.local').PublicHost -ne 'servidor.local') { throw 'Falla cambio explícito.' }
 $cases = 3
 foreach ($invalid in @('http://host','host:8090','host/path','0.0.0.0','*.local')) {
  $failed = $false
  try { Get-TruckEnvironment -PublicHost $invalid | Out-Null } catch { $failed = $true }
  if (!$failed) { throw "Se aceptó host inválido: $invalid" }
  $cases++
 }
 $failed = $false
 try { Get-TruckEnvironment -PublicHost 'otro-host' -RequireConfiguredHost | Out-Null } catch { $failed = $true }
 if (!$failed) { throw 'Se aceptó un host incompatible con issuer/CORS.' }
 $cases++
 foreach ($change in @(@('API_PORT=8090','API_PORT=8099'), @('KEYCLOAK_PORT=8091','KEYCLOAK_PORT=8099'), @("WEB_ORIGIN=http://${hostName}:4200",'WEB_ORIGIN=http://otro:4200'))) {
  [IO.File]::WriteAllText($envFile, $before.Replace($change[0],$change[1]))
  $failed = $false
  try { Get-TruckEnvironment -RequireConfiguredHost | Out-Null } catch { $failed = $true }
  if (!$failed) { throw 'Se aceptó un puerto u origen incompatible.' }
  $cases++
 }
 [IO.File]::WriteAllText($envFile, $before)
 Get-TruckEnvironment -RequireConfiguredHost | Out-Null
 if ([IO.File]::ReadAllText($envFile) -cne $before) { throw 'Se modificó .env al consultar.' }
 $cases++
 Write-Output "OK: $cases casos de configuración aislados."
} finally {
 Remove-Item -LiteralPath $envFile -ErrorAction SilentlyContinue
 Remove-Item -LiteralPath $helper -ErrorAction SilentlyContinue
 Remove-Item -LiteralPath $tools -ErrorAction SilentlyContinue
 Remove-Item -LiteralPath $fixture -ErrorAction SilentlyContinue
}
