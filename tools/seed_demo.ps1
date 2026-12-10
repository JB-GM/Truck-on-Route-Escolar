param([string]$PublicHost)
# Carga datos de demostración en la base de datos.
# Usar después de tools/start_local.ps1.
# Uso: .\tools\seed_demo.ps1 [-PublicHost 192.168.x.x]

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/environment.ps1"
$env = Get-TruckEnvironment -PublicHost $PublicHost

Write-Host "Cargando datos de demostración en $($env.DbHost):$($env.DbPort)/$($env.DbName)..."

$seedFile = Join-Path $PSScriptRoot 'seed_demo.sql'
$seedContent = Get-Content $seedFile -Raw -Encoding UTF8

$result = docker compose exec -T postgres psql `
  -U $env.DbUser `
  -d $env.DbName `
  -c $seedContent

if ($LASTEXITCODE -ne 0) {
  Write-Error "No se pudieron cargar los datos. Verifica que las migraciones estén aplicadas (tools/start_local.ps1)."
  exit 1
}

Write-Host ""
Write-Host "Datos demo cargados correctamente."
Write-Host "  - Contacto municipal: Municipio de San Marcos"
Write-Host "  - Camiones: TOR-001 y TOR-002"
Write-Host "  - Rutas: Ruta Norte y Ruta Sur (CDMX)"
Write-Host "  - Puntos de recolección: 3 por ruta"
Write-Host "  - Avisos: 1 por ruta"
Write-Host ""
Write-Host "Para completar la demo:"
Write-Host "  1. Panel → Choferes → Nuevo chofer (anota la contraseña temporal)"
Write-Host "  2. Panel → Programación → Nueva programación (hoy)"
Write-Host "  3. APK → Entrar con la contraseña temporal → Keycloak pide cambiarla"
