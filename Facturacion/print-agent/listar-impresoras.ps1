# Lista las impresoras de Windows en JSON (nombre y estado). Sin parámetros: el filtro por nombre
# lo hace windows-raw.js en Node (nunca se arma código de PowerShell con datos).
$ErrorActionPreference = "Stop"
@(Get-Printer -ErrorAction SilentlyContinue) | Select-Object Name, PrinterStatus, WorkOffline | ConvertTo-Json -Compress
exit 0
