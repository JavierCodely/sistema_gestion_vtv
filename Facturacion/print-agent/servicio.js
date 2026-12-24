// El agente armado con la impresión real (node-thermal-printer + spooler de Windows). Lo usan el
// agente suelto (index.js, `npm start`) y la app de escritorio, que lo arranca dentro de su mismo
// proceso (server/escritorio.js): así no hay que instalar ni abrir el agente aparte.
import { CharacterSet, PrinterTypes, ThermalPrinter } from "node-thermal-printer";
import { CONFIG_POR_DEFECTO, crearAgente } from "./agente.js";
import { anchoDePapel, armarTicket, armarTicketPrueba, limpiarTexto } from "./ticket.js";
import { crearWindows } from "./windows-raw.js";

/**
 * Servidor HTTP del agente (sin escuchar todavía).
 * @param {Partial<typeof CONFIG_POR_DEFECTO>} configuracion
 * @param {{ log?: (texto: string) => void, windows?: ReturnType<typeof crearWindows> }} [opciones]
 */
export function crearServidorAgente(configuracion = {}, { log = () => {}, windows } = {}) {
  const config = { ...CONFIG_POR_DEFECTO, ...configuracion };
  const win = windows ?? crearWindows();

  function crearImpresora(interfaz, papelMm) {
    return new ThermalPrinter({
      type: PrinterTypes.EPSON,
      interface: interfaz,
      width: anchoDePapel(papelMm),
      characterSet: CharacterSet.PC858_EURO,
      removeSpecialCharacters: false,
      driver: interfaz.startsWith("printer:") ? win.driver : undefined,
      options: { timeout: 5000 },
    });
  }

  const servidor = crearAgente({
    config,
    log,
    async listar() {
      return (await win.listarImpresoras()).map((p) => ({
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
          return await win.estado(interfaz.slice("printer:".length));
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
  return { servidor, config };
}
