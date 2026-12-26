// Agente de impresión ESC/POS (opción B): http://localhost:9100 → impresora térmica (EPSON/ESC-POS)
// de Windows por nombre o de red por tcp://IP:9100. La app lo llama desde el navegador; si no
// responde, la app imprime con el navegador (opción A). La app de escritorio no lo necesita: lo
// trae adentro (ver servicio.js).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { CONFIG_POR_DEFECTO } from "./agente.js";
import { crearServidorAgente } from "./servicio.js";

const AQUI = path.dirname(fileURLToPath(import.meta.url));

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

const { servidor, config } = crearServidorAgente(leerConfig(), { log: (t) => console.error(t) });

servidor.listen(config.puerto, config.host, () => {
  console.log(
    `Agente de impresión escuchando en http://localhost:${config.puerto} (impresora: ${config.impresora || "la que elijas en la app"})`,
  );
});
