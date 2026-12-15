# Inicia el entorno completo para el demo
# Uso: .\tools\start_demo.ps1

Set-Location $PSScriptRoot\..

Write-Host "Iniciando Docker..."
docker compose up -d
Start-Sleep 5

# Esperar que la API responda
Write-Host "Esperando API..."
for ($i = 0; $i -lt 20; $i++) {
  try { Invoke-RestMethod "http://localhost:8090/health" -TimeoutSec 2 | Out-Null; break }
  catch { Start-Sleep 2 }
}
Write-Host "API lista"

# Restaurar tunnels adb para todos los dispositivos conectados
$devices = adb devices | Select-String "device$" | ForEach-Object { ($_ -split "\s+")[0] }
if ($devices) {
  foreach ($dev in $devices) {
    adb -s $dev reverse tcp:8090 tcp:8090 | Out-Null
    adb -s $dev reverse tcp:8091 tcp:8091 | Out-Null
    adb -s $dev shell am start -n com.tuescuela.truck_on_route_mobile/.MainActivity | Out-Null
    Write-Host "Dispositivo $dev configurado y app lanzada"
  }
} else {
  Write-Host "No hay dispositivos Android conectados"
}

# Iniciar panel web
Get-Process -Name "node" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 1
Start-Process powershell -ArgumentList '-NoExit', '-Command', 'npx --yes serve -s "apps\admin\build\web" -l 4200'

Write-Host ""
Write-Host "Demo listo:"
Write-Host "  Web local:  http://localhost:4200"
Write-Host "  Web publica: https://adorable-yeot-487979.netlify.app"
Write-Host "  App movil:  ya abierta en el telefono"
