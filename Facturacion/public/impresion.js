// Impresión del ticket.
// Opción A (por defecto): HTML en un iframe oculto + window.print() (con Chrome abierto con
//   --kiosk-printing sale directo, sin diálogo).
// Opción B: el agente local ESC/POS (print-agent, http://localhost:9100/print). Si no responde, se
//   imprime con la opción A automáticamente y se avisa.

import { armarTicket } from "./ticket.js";

export const AGENTE_POR_DEFECTO = "http://localhost:9100";
export const ESPERA_AGENTE_MS = 4000;
/** Cabecera que exige el agente en todo pedido (print-agent/agente.js: CABECERA_AGENTE). */
export const CABECERA_AGENTE = { "X-Agente-VTV": "1" };

/** Normaliza la URL del agente: sin barra final ni "/print". */
export function urlAgente(config) {
  const url = String(config?.agente_url || AGENTE_POR_DEFECTO).trim();
  return url.replace(/\/+$/, "").replace(/\/print$/, "");
}

/** fetch con tiempo límite corto (el agente es local: si tarda, no está). */
async function pedirConLimite(pedir, url, opciones, ms) {
  const control = new AbortController();
  const reloj = setTimeout(() => control.abort(), ms);
  try {
    return await pedir(url, { ...opciones, signal: control.signal });
  } finally {
    clearTimeout(reloj);
  }
}

/**
 * Opción A: imprime un documento HTML desde un iframe oculto.
 * @returns {Promise<void>} cuando se mandó a imprimir
 */
export function imprimirEnNavegador(
  html,
  { documento = globalThis.document, quitarEnMs = 60_000 } = {},
) {
  return new Promise((resolve, reject) => {
    const marco = documento.createElement("iframe");
    marco.setAttribute("title", "Ticket para imprimir");
    marco.setAttribute("aria-hidden", "true");
    marco.setAttribute("tabindex", "-1");
    marco.style.cssText =
      "position:fixed;right:0;bottom:0;width:0;height:0;border:0;visibility:hidden;";

    let quitado = false;
    const quitar = () => {
      if (quitado) return;
      quitado = true;
      marco.remove();
    };

    // "load" del srcdoc llega cuando el ticket y sus imágenes (logo, QR) ya están cargados.
    marco.addEventListener(
      "load",
      () => {
        try {
          const ventana = marco.contentWindow;
          ventana.addEventListener?.("afterprint", () => setTimeout(quitar, 500), { once: true });
          ventana.focus?.();
          ventana.print();
          // Por si el navegador no avisa "afterprint": se limpia igual al rato.
          setTimeout(quitar, quitarEnMs);
          resolve();
        } catch (error) {
          quitar();
          reject(error);
        }
      },
      { once: true },
    );
    marco.srcdoc = html;
    documento.body.append(marco);
  });
}

/**
 * Opción B: manda la emisión al agente. Lanza un Error si no responde o responde mal.
 * @param {object} cuerpo { emision, papel_mm, impresora_nombre }
 */
export async function imprimirConAgente(
  config,
  cuerpo,
  { fetch: f, esperaMs = ESPERA_AGENTE_MS } = {},
) {
  const pedir = f ?? ((...a) => globalThis.fetch(...a));
  let respuesta;
  try {
    respuesta = await pedirConLimite(
      pedir,
      `${urlAgente(config)}/print`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", ...CABECERA_AGENTE },
        body: JSON.stringify(cuerpo),
      },
      esperaMs,
    );
  } catch {
    throw new Error(`el agente de impresión no responde en ${urlAgente(config)}`);
  }
  if (!respuesta.ok) {
    let detalle;
    try {
      detalle = (await respuesta.json())?.error ?? "";
    } catch {
      detalle = "";
    }
    throw new Error(
      `el agente de impresión respondió con error${detalle ? `: ${detalle}` : ` (${respuesta.status})`}`,
    );
  }
}

/**
 * Imprime una emisión con la opción configurada. Con el agente caído, usa el navegador.
 * @returns {Promise<{ modo: "navegador"|"agente", aviso: string|null }>}
 */
export async function imprimirEmision(emision, config, deps = {}) {
  const papel = Number(config?.papel_mm) === 58 ? 58 : 80;
  const html = () => armarTicket(emision, { papel, logo: config?.logo || undefined });
  const navegador = deps.imprimirEnNavegador ?? imprimirEnNavegador;
  if (config?.impresora_modo === "agente") {
    try {
      await imprimirConAgente(
        config,
        { emision, papel_mm: papel, impresora_nombre: config.impresora_nombre ?? null },
        deps,
      );
      return { modo: "agente", aviso: null };
    } catch (error) {
      await navegador(html(), deps);
      return {
        modo: "navegador",
        aviso: `No se pudo imprimir con el agente (${error.message}). Se imprimió con el navegador (opción A).`,
      };
    }
  }
  await navegador(html(), deps);
  return { modo: "navegador", aviso: null };
}

/**
 * Imprime un documento cualquiera (ticket de prueba) con la opción configurada.
 * Al agente le manda { prueba: true, emisor, papel_mm, impresora_nombre }.
 */
export async function imprimirPrueba(html, config, deps = {}) {
  const navegador = deps.imprimirEnNavegador ?? imprimirEnNavegador;
  if (config?.impresora_modo === "agente") {
    try {
      await imprimirConAgente(
        config,
        {
          prueba: true,
          emisor: {
            razon_social: config.razon_social,
            cuit: config.cuit,
            domicilio: config.domicilio,
          },
          papel_mm: Number(config.papel_mm) === 58 ? 58 : 80,
          impresora_nombre: config.impresora_nombre ?? null,
        },
        deps,
      );
      return { modo: "agente", aviso: null };
    } catch (error) {
      await navegador(html, deps);
      return {
        modo: "navegador",
        aviso: `No se pudo imprimir con el agente (${error.message}). Se imprimió con el navegador (opción A).`,
      };
    }
  }
  await navegador(html, deps);
  return { modo: "navegador", aviso: null };
}

/**
 * Impresoras de Windows que ve el agente (GET <agente>/impresoras), para elegirla de una lista.
 * @returns {Promise<{ impresoras: Array<{nombre: string, desconectada: boolean}>, predeterminada: string|null, papel_mm: number }>}
 * @throws Error con `agenteCaido = true` si el agente no responde.
 */
export async function listarImpresoras(config, { fetch: f, esperaMs = ESPERA_AGENTE_MS } = {}) {
  const pedir = f ?? ((...a) => globalThis.fetch(...a));
  let r;
  try {
    r = await pedirConLimite(
      pedir,
      `${urlAgente(config)}/impresoras`,
      { method: "GET", headers: CABECERA_AGENTE },
      esperaMs,
    );
  } catch {
    throw Object.assign(new Error(`El agente de impresión no responde en ${urlAgente(config)}`), {
      agenteCaido: true,
    });
  }
  const datos = await r.json().catch(() => null);
  if (!r.ok || !Array.isArray(datos?.impresoras)) {
    throw new Error(
      r.status === 404 || r.status === 501
        ? "El agente de impresión es una versión vieja que no lista las impresoras"
        : `El agente de impresión respondió con error${datos?.error ? `: ${datos.error}` : ` (${r.status})`}`,
    );
  }
  return {
    impresoras: datos.impresoras.map((p) => ({
      nombre: String(p.nombre),
      desconectada: Boolean(p.desconectada),
    })),
    predeterminada: datos.predeterminada ?? null,
    papel_mm: Number(datos.papel_mm) === 58 ? 58 : 80,
  };
}

/**
 * Chequeo de la impresora para "Verificar todo" (lo hace el navegador, no el servidor).
 * @returns {Promise<{ id, titulo, ok, detalle, solucion }>}
 */
export async function verificarImpresora(config, { fetch: f, esperaMs = ESPERA_AGENTE_MS } = {}) {
  const base = { id: "impresora", titulo: "La impresora responde" };
  const elegida = String(config?.impresora_nombre ?? "").trim();
  if (config?.impresora_modo === "agente" && elegida && !/^tcp:/i.test(elegida)) {
    // La impresora la eligió la app: se busca en la lista de Windows que da el agente.
    let lista;
    try {
      lista = await listarImpresoras(config, { fetch: f, esperaMs });
    } catch (error) {
      return {
        ...base,
        ok: false,
        detalle: `${error.message}.`,
        solucion: error.agenteCaido
          ? "Abrí el agente (carpeta print-agent: npm start) o revisá que arranque con Windows. Mientras tanto los tickets salen por el navegador (opción A)."
          : "Actualizá el agente de impresión (carpeta print-agent) y probá de nuevo.",
      };
    }
    const impresora = lista.impresoras.find((p) => p.nombre === elegida);
    if (!impresora) {
      return {
        ...base,
        ok: false,
        detalle: `El agente responde, pero en Windows no hay ninguna impresora "${elegida}".`,
        solucion:
          'En Configuración → Impresora tocá "Buscar impresoras" y elegila de la lista (el nombre tiene que ser exacto).',
      };
    }
    if (impresora.desconectada) {
      return {
        ...base,
        ok: false,
        detalle: `La impresora "${elegida}" está desconectada, sin papel o con error.`,
        solucion: "Revisá que esté prendida, con papel y conectada por USB.",
      };
    }
    return {
      ...base,
      ok: true,
      detalle: `El agente de impresión responde en ${urlAgente(config)} y la impresora "${elegida}" está lista.`,
      solucion: "",
    };
  }
  if (config?.impresora_modo === "agente") {
    const pedir = f ?? ((...a) => globalThis.fetch(...a));
    try {
      const r = await pedirConLimite(
        pedir,
        `${urlAgente(config)}/estado`,
        { method: "GET", headers: CABECERA_AGENTE },
        esperaMs,
      );
      if (!r.ok) throw new Error(String(r.status));
      let datos = null;
      try {
        datos = await r.json();
      } catch {
        datos = null;
      }
      if (datos && datos.ok === false) {
        return {
          ...base,
          ok: false,
          detalle: `El agente responde pero la impresora no: ${datos.error ?? datos.detalle ?? "sin detalle"}.`,
          solucion:
            "Revisá que la impresora esté prendida, con papel y conectada por USB, y que el nombre de la impresora en Configuración sea igual al de Windows.",
        };
      }
      return {
        ...base,
        ok: true,
        detalle: `El agente de impresión responde en ${urlAgente(config)}${
          datos?.impresora ? ` (impresora: ${datos.impresora})` : ""
        }.`,
        solucion: "",
      };
    } catch {
      return {
        ...base,
        ok: false,
        detalle: `El agente de impresión no responde en ${urlAgente(config)}.`,
        solucion:
          "Abrí el agente (carpeta print-agent: npm start) o revisá que arranque con Windows. Mientras tanto los tickets salen por el navegador (opción A).",
      };
    }
  }
  return {
    ...base,
    ok: true,
    detalle:
      'Imprimís con el navegador (opción A): no se puede comprobar sola. Tocá "Imprimir ticket de prueba" en Configuración y fijate que salga bien.',
    solucion: "",
  };
}
