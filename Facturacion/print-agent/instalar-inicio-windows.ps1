# Crea un acceso directo en la carpeta Inicio de Windows para que el agente de impresión arranque solo
# al iniciar sesión (minimizado). Ejecutarlo una vez, con el usuario que usa la impresora:
#
#   Clic derecho en este archivo → "Ejecutar con PowerShell"
#   (o en una consola: powershell -ExecutionPolicy Bypass -File instalar-inicio-windows.ps1)
#
# Para quitarlo: -Quitar
param([switch]$Quitar)
$ErrorActionPreference = "Stop"

$carpetaAgente = Split-Path -Parent $MyInvocation.MyCommand.Path
$inicio = [Environment]::GetFolderPath("Startup")
$acceso = Join-Path $inicio "Agente de impresion VTV.lnk"

if ($Quitar) {
  if (Test-Path $acceso) { Remove-Item $acceso; Write-Host "Listo: el agente ya no arranca con Windows." }
  else { Write-Host "No había un acceso directo para quitar." }
  exit 0
}

$node = (Get-Command node.exe -ErrorAction SilentlyContinue).Source
if (-not $node) {
  Write-Host "No se encontró Node.js. Instalalo desde https://nodejs.org (versión LTS) y volvé a ejecutar este script." -ForegroundColor Red
  exit 1
}
if (-not (Test-Path (Join-Path $carpetaAgente "node_modules\node-thermal-printer"))) {
  Write-Host "Primero instalá el agente: abrí una consola en esta carpeta y ejecutá  npm install" -ForegroundColor Red
  exit 1
}

$shell = New-Object -ComObject WScript.Shell
$lnk = $shell.CreateShortcut($acceso)
$lnk.TargetPath = $node
$lnk.Arguments = "`"$(Join-Path $carpetaAgente 'index.js')`""
$lnk.WorkingDirectory = $carpetaAgente
$lnk.WindowStyle = 7   # minimizado
$lnk.Description = "Agente de impresión de tickets (Facturación ARCA - Sistema VTV)"
$lnk.Save()

Write-Host "Listo: el agente de impresión arranca solo con Windows." -ForegroundColor Green
Write-Host "Acceso directo: $acceso"
Write-Host "Para usarlo ahora sin reiniciar: npm start (en esta carpeta) y en la app, Configuración → Impresora → Buscar impresoras."
