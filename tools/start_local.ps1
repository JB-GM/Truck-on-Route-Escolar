param([string]$PublicHost)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost
$PublicHost = $environment.PublicHost
Set-Location (Split-Path $PSScriptRoot -Parent)
function Run([string]$program,[string[]]$arguments){
 $previous=$ErrorActionPreference
 try{$ErrorActionPreference='Continue';& $program @arguments;$code=$LASTEXITCODE}finally{$ErrorActionPreference=$previous}
 if($code -ne 0){throw "Falló $program (salida $code). Revisa el mensaje anterior."}
}
if(!(Test-Path '.env')){Push-Location api;try{Run 'dart' @('pub','get','--enforce-lockfile');Run 'dart' @('run','tool/create_env.dart')}finally{Pop-Location}}
Run 'docker' @('compose','up','-d','postgres','keycloak','pgadmin')
$ready=$false
for($attempt=0;$attempt -lt 90;$attempt++){
 try{Invoke-RestMethod "http://${PublicHost}:8091/realms/truck/.well-known/openid-configuration" | Out-Null;$ready=$true;break}catch{Start-Sleep -Seconds 2}
}
if(!$ready){throw 'Keycloak no quedó disponible. Revisa docker compose logs keycloak.'}
Run 'docker' @('run','--rm','--network','truck-on-route-escolar_default','--env-file','.env','-e','DB_HOST=postgres','-v',"${PWD}/api:/app",'-v','/app/.dart_tool','-w','/app','dart:3.13.2-sdk','sh','-c','dart pub get --enforce-lockfile && dart run tool/migrate.dart')
& "$PSScriptRoot/configure_local.ps1" -PublicHost $PublicHost
if(!$?){throw 'No se pudo configurar Keycloak.'}
Run 'docker' @('compose','up','-d','--no-deps','--build','api')
for($attempt=0;$attempt -lt 30;$attempt++){
 try{Invoke-RestMethod "http://${PublicHost}:8090/ready"|Out-Null;Write-Output 'API y PostgreSQL listos. Credenciales de administración: .local/ACCESS.txt. Continúa con tools/run_admin.ps1.';exit 0}catch{Start-Sleep -Seconds 1}
}
throw 'La API no quedó lista. Revisa docker compose logs api.'
