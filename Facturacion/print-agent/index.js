// Agente de impresión ESC/POS (opción B): http://localhost:9100 → impresora térmica (EPSON/ESC-POS)
// de Windows por nombre o de red por tcp://IP:9100. La app lo llama desde el navegador; si no
// responde, la app imprime con el navegador (opción A).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { CharacterSet, PrinterTypes, ThermalPrinter } from "node-thermal-printer";
import { CONFIG_POR_DEFECTO, crearAgente } from "./agente.js";
import { anchoDePapel, armarTicket, armarTicketPrueba, limpiarTexto } from "./ticket.js";
import { crearWindows } from "./windows-raw.js";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const windows = crearWindows();

function leerConfig() {
  const archivo = path.join(AQUI, "config.json");
  if (!fs.existsSync(archivo)) return { ...CONFIG_POR_DEFECTO };
  try {
    return { ...CONFIG_POR_DEFECTO, ...JSON.parse(fs.readFileSync(archivo, "utf8")) };
  } catch (error) {
    console.error(`config.json no es un JSON válido: ${error.message}`);
    process.exit(1);
  }
}

function crearImpresora(interfaz, papelMm) {
  return new ThermalPrinter({
    type: PrinterTypes.EPSON,
    interface: interfaz,
    width: anchoDePapel(papelMm),
    characterSet: CharacterSet.PC858_EURO,
    removeSpecialCharacters: false,
    driver: interfaz.startsWith("printer:") ? windows.driver : undefined,
    options: { timeout: 5000 },
  });
}

const config = leerConfig();
const servidor = crearAgente({
  config,
  log: (t) => console.error(t),
  async listar() {
    return (await windows.listarImpresoras()).map((p) => ({
      nombre: p.name,
      desconectada: p.desconectada,
    }));
  },
  async imprimir({ tipo, emision, emisor, interfaz, papel_mm: papel }) {
    const impresora = crearImpresora(interfaz, papel);
    const ancho = anchoDePapel(papel);
    if (tipo === "prueba") armarTicketPrueba(impresora, emisor, { ancho });
    else armarTicket(impresora, emision, { ancho });
    const documento =
      tipo === "prueba" ? "Ticket de prueba" : `Comprobante ${emision.numero_formateado ?? ""}`;
    await impresora.execute({ docname: limpiarTexto(documento).slice(0, 60) });
  },
  async estado(interfaz) {
    try {
      if (interfaz.startsWith("printer:"))
        return await windows.estado(interfaz.slice("printer:".length));
      const ok = await crearImpresora(interfaz, config.papel_mm).isPrinterConnected();
      return ok ? { ok: true } : { ok: false, error: "La impresora de red no responde" };
    } catch (error) {
      return {
        ok: false,
        error: error?.message || "La impresora no está conectada o no existe con ese nombre",
      };
    }
  },
});

servidor.listen(config.puerto, config.host, () => {
  console.log(
    `Agente de impresión escuchando en http://localhost:${config.puerto} (impresora: ${config.impresora || "la que elijas en la app"})`,
  );
});
