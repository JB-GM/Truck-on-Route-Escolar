# Configuración pública común; no exportar secretos de .env a los clientes.
function Get-TruckEnvironment {
 param([string]$PublicHost, [switch]$RequireConfiguredHost)
 $root = Split-Path $PSScriptRoot -Parent
 $values = @{}
 $envPath = Join-Path $root '.env'
 if (Test-Path -LiteralPath $envPath) {
  foreach ($line in Get-Content -LiteralPath $envPath) {
   if ($line -match '^(API_PORT|KEYCLOAK_PORT|KEYCLOAK_ISSUER|WEB_ORIGIN)=(.*)$') {
    $values[$Matches[1]] = $Matches[2].Trim().Trim('"', "'")
   }
  }
 }
 foreach ($port in @(@('API_PORT','8090'), @('KEYCLOAK_PORT','8091'))) {
  if ($values[$port[0]] -and $values[$port[0]] -ne $port[1]) {
   throw "Esta entrega usa $($port[0])=$($port[1]); corrige .env antes de continuar."
  }
 }
 $savedIssuer = $values['KEYCLOAK_ISSUER']
 if ([string]::IsNullOrWhiteSpace($PublicHost)) {
  if ($savedIssuer) { $PublicHost = ([uri]$savedIssuer).Host }
  else { $PublicHost = 'localhost' }
 }
 # Solo hostname/IPv4: evita aceptar URLs, rutas, puertos o comodines.
 if ($PublicHost -notmatch '^[a-zA-Z0-9](?:[a-zA-Z0-9.-]*[a-zA-Z0-9])?$' -or
     [uri]::CheckHostName($PublicHost) -eq [UriHostNameType]::Unknown -or
     $PublicHost -eq '0.0.0.0') {
  throw 'PublicHost debe ser una IPv4 o nombre de equipo, sin http://, puerto ni ruta.'
 }
 $result = [pscustomobject]@{
  PublicHost = $PublicHost
  ApiBaseUrl = "http://${PublicHost}:8090"
  Issuer = "http://${PublicHost}:8091/realms/truck"
  WebOrigin = "http://${PublicHost}:4200"
 }
 if ($RequireConfiguredHost -and
     (($savedIssuer -and $savedIssuer -cne $result.Issuer) -or
      ($values['WEB_ORIGIN'] -and $values['WEB_ORIGIN'] -cne $result.WebOrigin))) {
  throw "El host no coincide con .env. En el servidor ejecuta tools/start_local.ps1 -PublicHost $PublicHost antes de compilar o abrir el panel."
 }
 return $result
}
