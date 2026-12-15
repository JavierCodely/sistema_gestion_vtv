// Impresión en una impresora de Windows por su nombre: los bytes ESC/POS van en modo RAW al spooler
// (winspool.drv) con PowerShell. Sin módulos nativos.
//
// Nunca se arma código de PowerShell con datos: siempre `powershell.exe -File <script>.ps1` con los
// valores como argumentos separados (execFile, sin shell), y la lista de impresoras se filtra en Node.
import { execFile } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
export const SCRIPT_RAW = path.join(AQUI, "enviar-raw.ps1");
export const SCRIPT_LISTAR = path.join(AQUI, "listar-impresoras.ps1");

/** argv de powershell.exe para correr un .ps1 con argumentos literales. */
export function argumentosPowershell(script, argumentos = []) {
  return [
    "-NoProfile",
    "-NonInteractive",
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    script,
    ...argumentos,
  ];
}

/** Ejecutor real: powershell.exe con execFile (sin shell). */
export function ejecutarPowershell(script, argumentos, { timeout = 30000 } = {}) {
  return new Promise((resolve, reject) => {
    execFile(
      "powershell.exe",
      argumentosPowershell(script, argumentos),
      { windowsHide: true, timeout, encoding: "utf8" },
      (error, stdout, stderr) => {
        if (error) {
          reject(new Error(String(stderr || error.message).trim() || "PowerShell falló"));
        } else resolve(String(stdout));
      },
    );
  });
}

// PrinterStatus llega como número (banderas de Win32_Printer/MSFT_Printer): error 0x2, sin papel 0x10,
// desconectada 0x80, no disponible 0x1000. En PowerShell 7 puede llegar como texto.
const ESTADOS_SIN_SERVICIO = 0x2 | 0x10 | 0x80 | 0x1000;

function fueraDeServicio(p) {
  if (p.WorkOffline === true) return true;
  const estado = p.PrinterStatus;
  if (typeof estado === "number") return (estado & ESTADOS_SIN_SERVICIO) !== 0;
  return /offline|error|notavailable|paperout/i.test(String(estado ?? ""));
}

function aImpresoras(salida) {
  const texto = String(salida ?? "").trim();
  if (!texto) return [];
  const datos = JSON.parse(texto);
  return (Array.isArray(datos) ? datos : [datos]).map((p) => ({
    name: String(p.Name),
    desconectada: fueraDeServicio(p),
  }));
}

/**
 * @param {{ejecutar?: (script: string, argumentos: string[]) => Promise<string>}} [deps]
 *   en los tests, un ejecutor falso que anota qué se corrió (nunca PowerShell real)
 */
export function crearWindows({ ejecutar = ejecutarPowershell } = {}) {
  async function listarImpresoras() {
    return aImpresoras(await ejecutar(SCRIPT_LISTAR, []));
  }

  /** Estado de una impresora por nombre exacto (comparado en Node). */
  async function estado(nombre) {
    const impresora = (await listarImpresoras()).find((p) => p.name === nombre);
    if (!impresora) return { ok: false, error: `No hay ninguna impresora "${nombre}" en Windows` };
    if (impresora.desconectada)
      return {
        ok: false,
        error: `La impresora "${nombre}" está desconectada, sin papel o con error`,
      };
    return { ok: true };
  }

  async function enviar(nombre, datos, documento = "Ticket ARCA") {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "ticket-"));
    const archivo = path.join(dir, "ticket.bin");
    try {
      fs.writeFileSync(archivo, datos);
      return await ejecutar(SCRIPT_RAW, [
        "-Impresora",
        nombre,
        "-Archivo",
        archivo,
        "-Documento",
        documento,
      ]);
    } finally {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }

  // "Driver" con la forma que pide node-thermal-printer para la interfaz printer:<nombre>. Solo usa
  // printDirect (el nombre nunca es "auto": lo rechaza agente.js); el estado se consulta con estado().
  const driver = {
    getPrinters() {
      throw new Error("Usá estado(): la lista de impresoras se consulta de forma asíncrona");
    },
    getPrinter() {
      throw new Error("Usá estado(): la lista de impresoras se consulta de forma asíncrona");
    },
    printDirect({ data, printer, docname, success, error }) {
      enviar(printer, data, docname || "Ticket ARCA").then(
        (salida) => success(String(salida).trim() || "ok"),
        (e) => error(e),
      );
    },
  };

  return { listarImpresoras, estado, enviar, driver };
}
