# Envía un archivo de bytes ESC/POS a una impresora de Windows en modo RAW (sin pasar por el driver
# gráfico). Lo usa windows-raw.js; no hace falta ejecutarlo a mano.
param(
  [Parameter(Mandatory = $true)][string]$Impresora,
  [Parameter(Mandatory = $true)][string]$Archivo,
  [string]$Documento = "Ticket ARCA"
)
$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class ImpresionRaw {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public class DOCINFO { public string pDocName; public string pOutputFile; public string pDataType; }
  [DllImport("winspool.drv", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern bool OpenPrinter(string nombre, out IntPtr h, IntPtr def);
  [DllImport("winspool.drv", SetLastError = true)] public static extern bool ClosePrinter(IntPtr h);
  [DllImport("winspool.drv", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern int StartDocPrinter(IntPtr h, int nivel, [In] DOCINFO di);
  [DllImport("winspool.drv", SetLastError = true)] public static extern bool EndDocPrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)] public static extern bool StartPagePrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)] public static extern bool EndPagePrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)]
  public static extern bool WritePrinter(IntPtr h, byte[] datos, int largo, out int escritos);
  public static int Enviar(string impresora, byte[] datos, string documento) {
    IntPtr h;
    if (!OpenPrinter(impresora, out h, IntPtr.Zero)) throw new Exception("No existe la impresora: " + impresora);
    try {
      var di = new DOCINFO { pDocName = documento, pDataType = "RAW" };
      int trabajo = StartDocPrinter(h, 1, di);
      if (trabajo == 0) throw new Exception("Windows no aceptó el trabajo de impresión");
      try {
        StartPagePrinter(h);
        int escritos;
        if (!WritePrinter(h, datos, datos.Length, out escritos) || escritos != datos.Length)
          throw new Exception("No se pudo mandar el ticket completo a la impresora");
        EndPagePrinter(h);
      } finally { EndDocPrinter(h); }
      return trabajo;
    } finally { ClosePrinter(h); }
  }
}
"@

$datos = [System.IO.File]::ReadAllBytes($Archivo)
[ImpresionRaw]::Enviar($Impresora, $datos, $Documento)
