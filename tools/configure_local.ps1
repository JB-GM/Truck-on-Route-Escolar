param([string]$PublicHost)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/environment.ps1"
$environment = Get-TruckEnvironment -PublicHost $PublicHost
$PublicHost = $environment.PublicHost
Set-Location (Split-Path $PSScriptRoot -Parent)
$values=@{}
Get-Content -LiteralPath '.env' | ForEach-Object {if($_ -match '^([A-Z0-9_]+)=(.*)$'){$values[$Matches[1]]=$Matches[2].Trim('"',"'")}}
function Set-LocalValue([string]$key,[string]$value){
 $values[$key]=$value
 $content=[IO.File]::ReadAllText((Join-Path $PWD '.env'))
 if($content -match "(?m)^$key="){$content=[regex]::Replace($content,"(?m)^$key=.*$",[System.Text.RegularExpressions.MatchEvaluator]{param($m) "$key=$value"})}else{$content=$content.TrimEnd()+"`n$key=$value`n"}
 [IO.File]::WriteAllText((Join-Path $PWD '.env'),$content)
}
$base="http://${PublicHost}:8091"
$bootstrap=Invoke-RestMethod -Method Post -Uri "$base/realms/master/protocol/openid-connect/token" -Body @{client_id='admin-cli';grant_type='password';username='admin';password=$values['KEYCLOAK_ADMIN_PASSWORD']}
$headers=@{Authorization="Bearer $($bootstrap.access_token)"}
function KC([string]$method,[string]$path,$body=$null){
 $args=@{Method=$method;Uri="$base/admin/realms/truck$path";Headers=$headers;ContentType='application/json'}
 if($null -ne $body){$args.Body=[Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $body -Depth 40 -Compress))}
 $result=Invoke-RestMethod @args
 if($null -ne $result){Write-Output $result}
}
$client=@(KC GET '/clients?clientId=truck-api-service')
if($client.Count -eq 0){KC POST '/clients' @{clientId='truck-api-service';enabled=$true;publicClient=$false;serviceAccountsEnabled=$true;standardFlowEnabled=$false;directAccessGrantsEnabled=$false;protocol='openid-connect'} | Out-Null;$client=@(KC GET '/clients?clientId=truck-api-service')}
$client=$client[0];while($client -is [Array]){$client=$client[0]}
foreach($property in @{publicClient=$false;serviceAccountsEnabled=$true;standardFlowEnabled=$false;directAccessGrantsEnabled=$false}.GetEnumerator()){$client | Add-Member -MemberType NoteProperty -Name $property.Key -Value $property.Value -Force}
KC PUT "/clients/$($client.id)" $client | Out-Null
$serviceUser=KC GET "/clients/$($client.id)/service-account-user"
$management=@(KC GET '/clients?clientId=realm-management')[0]
$roles=@();foreach($name in @('manage-users','view-users','query-users')){$roles+=KC GET "/clients/$($management.id)/roles/$name"}
KC POST "/users/$($serviceUser.id)/role-mappings/clients/$($management.id)" $roles | Out-Null
$scope=@(KC GET '/client-scopes' | Where-Object name -eq 'kc-admin-api')
if($scope.Count -eq 0){throw 'Falta el client scope kc-admin-api en Keycloak.'}
KC PUT "/clients/$($client.id)/default-client-scopes/$($scope[0].id)" | Out-Null
$secret=KC GET "/clients/$($client.id)/client-secret"
Set-LocalValue 'KEYCLOAK_SERVICE_CLIENT_SECRET' $secret.value
Set-LocalValue 'KEYCLOAK_ISSUER' "$base/realms/truck"
Set-LocalValue 'KEYCLOAK_JWKS_URL' 'http://keycloak:8080/realms/truck/protocol/openid-connect/certs'
Set-LocalValue 'KEYCLOAK_ADMIN_URL' 'http://keycloak:8080'
Set-LocalValue 'KEYCLOAK_REALM' 'truck'
Set-LocalValue 'WEB_ORIGIN' "http://${PublicHost}:4200"
$web=@(KC GET '/clients?clientId=truck-admin-web')[0]
$web.redirectUris=@("http://${PublicHost}:4200/*");$web.webOrigins=@("http://${PublicHost}:4200")
KC PUT "/clients/$($web.id)" $web | Out-Null
# Driver solo requiere los campos acordados; email/apellido no bloquean su primer acceso.
$profile=KC GET '/users/profile'
foreach($attribute in $profile.attributes){if($attribute.name -in @('email','lastName')){$attribute.PSObject.Properties.Remove('required')}}
KC PUT '/users/profile' $profile | Out-Null
$username='admin.truck.local'
$user=@(KC GET "/users?username=$username&exact=true")
if($user.Count -eq 0){
 $password='Local-'+[Guid]::NewGuid().ToString('N')+'!'
 KC POST '/users' @{username=$username;enabled=$true;firstName='Administración';lastName='Local';email='admin.truck@example.invalid';emailVerified=$true;credentials=@(@{type='password';value=$password;temporary=$false})} | Out-Null
 $user=@(KC GET "/users?username=$username&exact=true")
 New-Item -ItemType Directory -Force .local | Out-Null
 [IO.File]::WriteAllText((Join-Path $PWD '.local/ACCESS.txt'),"Acceso local Truck on Route`nUsuario: $username`nContraseña: $password`nPanel: http://localhost:4200`nKeycloak: http://localhost:8091/realms/truck`nNo publicar este archivo ni compartir capturas.`n")
}
$role=KC GET '/roles/administrador'
KC POST "/users/$($user[0].id)/role-mappings/realm" @($role) | Out-Null
$accessPath=Join-Path $PWD '.local/ACCESS.txt'
if(Test-Path $accessPath){$accessText=[IO.File]::ReadAllText($accessPath);$accessText=[regex]::Replace($accessText,'(?m)^Panel:.*$',"Panel: http://${PublicHost}:4200");$accessText=[regex]::Replace($accessText,'(?m)^Keycloak:.*$',"Keycloak: $base/realms/truck");[IO.File]::WriteAllText($accessPath,$accessText)}
Write-Output 'Keycloak configurado. Credenciales locales en .local/ACCESS.txt (excluido de Git).'
Remove-Variable bootstrap,headers,secret,password -ErrorAction SilentlyContinue
