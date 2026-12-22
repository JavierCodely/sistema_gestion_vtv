// Verificar todo: chequeos del servidor + impresora (en el navegador), facturas de prueba y
// tabla de errores comunes de ARCA.

import { pestanas, pestanaDeLaUrl, recordarPestana } from "../lib/teclado.js";
import { h, reemplazar } from "../lib/dom.js";
import { notificar, pedirTexto } from "../lib/dialogos.js";
import { avisoCuit, soloDigitos } from "../lib/cuit.js";
import { verificarImpresora } from "../impresion.js";
import { vistaEmision, imprimirPorId, reintentar } from "../lib/emisiones.js";

/** Una fila ✅/❌ con su solución. */
export function filaChequeo(c) {
  return h(
    "li",
    { class: `chequeo ${c.ok ? "ok" : "mal"}`, "data-id": c.id },
    h("span", { class: "icono", "aria-hidden": "true" }, c.ok ? "✅" : "❌"),
    h(
      "div",
      {},
      h(
        "strong",
        {},
        c.titulo,
        h("span", { class: "solo-lectores" }, c.ok ? ": bien" : ": hay un problema"),
      ),
      c.detalle ? h("p", {}, c.detalle) : null,
      !c.ok && c.solucion
        ? h("p", { class: "solucion" }, h("strong", {}, "Cómo se arregla: "), c.solucion)
        : null,
    ),
  );
}

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  const listaChequeos = h("ul", { class: "chequeos", "aria-live": "polite" });
  const resumen = h("p", { role: "status" });
  const botonVerificar = h(
    "button",
    { class: "boton primario grande", onclick: verificarTodo },
    "🔍 Verificar todo",
  );
  const produccion = ctx.estado()?.ambiente === "produccion";
  const resultadoPrueba = h("div", { "aria-live": "polite" });
  const tablaErrores = h("div", { class: "contenedor-tabla" }, h("p", {}, "Cargando…"));

  const botonB = h(
    "button",
    { class: "boton", disabled: produccion, onclick: () => emitirPrueba("B") },
    "Emitir factura B de prueba ($121)",
  );
  const botonA = h(
    "button",
    { class: "boton", disabled: produccion, onclick: () => emitirPrueba("A") },
    "Emitir factura A de prueba",
  );

  const seccionRevisar = h(
    "section",
    { class: "tarjeta" },
    h("h2", {}, "1. Revisar que todo esté bien"),
    h(
      "p",
      {},
      "Revisa el certificado, la conexión con ARCA, el punto de venta, la base de datos y la impresora.",
    ),
    botonVerificar,
    resumen,
    listaChequeos,
  );
  const seccionPruebas = h(
    "section",
    { class: "tarjeta" },
    h("h2", {}, "2. Facturas de prueba"),
    produccion
      ? h(
          "p",
          { class: "aviso" },
          "Estás en PRODUCCIÓN: las facturas de prueba solo se pueden hacer en homologación.",
        )
      : h("p", {}, "Solo en homologación: no tienen validez fiscal y no usan ventas reales."),
    h("div", { class: "acciones" }, botonB, botonA),
    resultadoPrueba,
  );
  const seccionErrores = h(
    "section",
    { class: "tarjeta" },
    h("h2", {}, "3. Errores comunes de ARCA y cómo se arreglan"),
    tablaErrores,
  );
  // Pestañas: cada parte entra entera en la pantalla (←/→ para cambiar).
  const vista = pestanas(
    [
      { id: "revisar", titulo: "1. Revisar todo", contenido: seccionRevisar },
      { id: "pruebas", titulo: "2. Facturas de prueba", contenido: seccionPruebas },
      { id: "errores", titulo: "3. Errores comunes", contenido: seccionErrores },
    ],
    { etiqueta: "Partes de Verificar", inicial: pestanaDeLaUrl(), alCambiar: recordarPestana },
  );
  contenedor.classList.add("ocupa-alto");
  reemplazar(contenedor, vista.elemento);

  async function verificarTodo() {
    botonVerificar.disabled = true;
    botonVerificar.textContent = "Verificando… (puede tardar)";
    reemplazar(listaChequeos);
    resumen.textContent = "";
    const chequeos = [];
    try {
      const r = await api.post("/api/verificacion");
      chequeos.push(...(r.chequeos ?? []));
    } catch (error) {
      chequeos.push({
        id: "servidor",
        titulo: "El servidor de facturación responde",
        ok: false,
        detalle: error.message,
        solucion:
          "Revisá que el programa esté abierto (npm start) y que el archivo .env esté completo.",
      });
    }
    try {
      const config = await ctx.configuracion();
      chequeos.push(await verificarImpresora(config));
    } catch (error) {
      chequeos.push({
        id: "impresora",
        titulo: "La impresora responde",
        ok: false,
        detalle: error.message,
        solucion: "Revisá la configuración de la impresora.",
      });
    }
    reemplazar(listaChequeos, chequeos.map(filaChequeo));
    const mal = chequeos.filter((c) => !c.ok).length;
    resumen.textContent =
      mal === 0
        ? "¡Todo bien! ✅ Ya podés facturar."
        : `Hay ${mal} ${mal === 1 ? "cosa" : "cosas"} para arreglar (❌). Mirá la solución de cada una.`;
    botonVerificar.disabled = false;
    botonVerificar.textContent = "🔍 Verificar todo";
    try {
      await ctx.recargarEstado();
    } catch {
      // no importa
    }
  }

  async function emitirPrueba(clase) {
    let cliente;
    if (clase === "A") {
      const cuit = await pedirTexto(
        [
          "Para la Factura A de prueba hace falta un CUIT de un Responsable Inscripto (puede ser el tuyo o uno de prueba).",
        ],
        {
          titulo: "Factura A de prueba",
          etiqueta: "CUIT del cliente de prueba",
          si: "Emitir",
          validar: (t) =>
            avisoCuit(t) ?? (soloDigitos(t).length === 11 ? null : "Escribí el CUIT (11 números)."),
        },
      );
      if (cuit === null) return;
      cliente = { doc_nro: soloDigitos(cuit), nombre: "Cliente de prueba" };
    }
    reemplazar(resultadoPrueba, h("p", { role: "status" }, "Enviando a ARCA…"));
    try {
      const r = await api.post("/api/facturas/prueba", cliente ? { clase, cliente } : { clase });
      mostrar(r.emision);
      if (r.emision?.estado === "autorizada") await imprimirPorId(ctx, r.emision.id);
    } catch (error) {
      reemplazar(resultadoPrueba, h("p", { class: "error", role: "alert" }, error.message));
    }
  }

  function mostrar(emision) {
    reemplazar(
      resultadoPrueba,
      vistaEmision(emision, {
        alImprimir: (e) => imprimirPorId(ctx, e.id),
        alReintentar: async (e) => {
          try {
            const nueva = await reintentar(ctx, e);
            mostrar(nueva);
            if (nueva.estado === "autorizada") await imprimirPorId(ctx, nueva.id);
          } catch (error) {
            notificar(error.message, "error");
          }
        },
      }),
    );
  }

  try {
    const errores = await api.get("/api/errores-arca");
    reemplazar(
      tablaErrores,
      h(
        "table",
        { class: "tabla apilada" },
        h(
          "thead",
          {},
          h(
            "tr",
            {},
            ["Código", "Qué pasó", "Qué quiere decir", "Cómo se arregla"].map((t) =>
              h("th", { scope: "col" }, t),
            ),
          ),
        ),
        h(
          "tbody",
          {},
          (errores ?? []).map((e) =>
            h(
              "tr",
              {},
              h("td", { "data-label": "Código" }, String(e.codigo ?? "—")),
              h("td", { "data-label": "Qué pasó" }, e.titulo ?? ""),
              h("td", { "data-label": "Qué quiere decir" }, e.explicacion ?? ""),
              h("td", { "data-label": "Cómo se arregla" }, e.solucion ?? ""),
            ),
          ),
        ),
      ),
    );
  } catch (error) {
    reemplazar(
      tablaErrores,
      h("p", { class: "error" }, `No se pudo leer la tabla de errores: ${error.message}`),
    );
  }
}
