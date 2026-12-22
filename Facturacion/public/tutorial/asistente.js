// Asistente de configuración / tutorial a pantalla completa: barra de progreso, Anterior/Siguiente,
// índice, salir y retomar. El progreso se guarda en la API (/api/tutorial) con respaldo en
// localStorage (por si la API no responde).

import { h, reemplazar, nodoDesdeHtml, idUnico } from "../lib/dom.js";
import {
  PARTES,
  PASOS,
  indiceDe,
  PASO_POR_FALTANTE,
  rellenar,
  faltantes,
  unirDatos,
} from "./pasos.js";
import { ilustracion } from "./ilustraciones.js";
import { CARPETA_CAPTURAS } from "./capturas.js";

export const CLAVE_RESPALDO = "facturacion-tutorial";

function almacenLocal() {
  try {
    return globalThis.localStorage ?? null;
  } catch {
    return null;
  }
}

/**
 * Índices marcados del checklist de un paso. Acepta [0, 2] (lo que guarda el asistente) y también
 * [true, false, true] (por si el progreso se guardó desde otro lado).
 */
export function indicesMarcados(valor) {
  if (!Array.isArray(valor)) return [];
  if (valor.some((x) => typeof x === "boolean"))
    return valor.flatMap((x, i) => (x === true ? [i] : []));
  return valor.filter((x) => Number.isInteger(x) && x >= 0);
}

function progresoVacio() {
  return { paso: 0, hechos: {}, terminado: false };
}

/** Normaliza lo que viene de la API o del respaldo. */
export function normalizarProgreso(p) {
  const base = progresoVacio();
  if (!p || typeof p !== "object") return base;
  const paso = Number.isInteger(Number(p.paso)) ? Number(p.paso) : 0;
  return {
    paso: Math.min(Math.max(paso, 0), PASOS.length - 1),
    hechos: p.hechos && typeof p.hechos === "object" && !Array.isArray(p.hechos) ? p.hechos : {},
    terminado: Boolean(p.terminado),
  };
}

/**
 * @param {object} deps
 * @param {HTMLElement} deps.raiz donde se dibuja el asistente
 * @param {{ get: Function, put: Function }} deps.api
 * @param {Storage|null} [deps.almacen] localStorage (respaldo)
 * @param {(nombre: string) => Promise<boolean>} deps.existeCaptura
 * @param {() => Promise<object>} [deps.obtenerDatos] datos de la app (cuit, razon_social, alias…)
 * @param {(ruta: string) => void} [deps.alNavegar]
 * @param {{ writeText: (t: string) => Promise<void> }} [deps.portapapeles]
 */
export function crearAsistente({
  raiz,
  api,
  almacen,
  existeCaptura,
  obtenerDatos = async () => ({}),
  alNavegar = () => {},
  portapapeles,
}) {
  const guardado = almacen === undefined ? almacenLocal() : almacen;
  let progreso = progresoVacio();
  let cargado = false;
  let datosApp = {};
  let overlay = null;
  let indiceVisible = false;
  let dibujo = 0;
  let ultimoGuardado = Promise.resolve();
  let avisoGuardado = "";

  // --- Progreso -------------------------------------------------------------------------------
  function leerRespaldo() {
    try {
      const texto = guardado?.getItem(CLAVE_RESPALDO);
      return texto ? JSON.parse(texto) : null;
    } catch {
      return null;
    }
  }

  function escribirRespaldo() {
    try {
      guardado?.setItem(CLAVE_RESPALDO, JSON.stringify(progreso));
    } catch {
      // Sin localStorage: queda solo en la API.
    }
  }

  async function cargarProgreso() {
    try {
      const desdeApi = await api.get("/api/tutorial");
      progreso = normalizarProgreso(desdeApi);
      escribirRespaldo();
    } catch {
      progreso = normalizarProgreso(leerRespaldo());
    }
    cargado = true;
    return progreso;
  }

  function guardar() {
    escribirRespaldo();
    ultimoGuardado = (async () => {
      try {
        await api.put("/api/tutorial", {
          paso: progreso.paso,
          hechos: progreso.hechos,
          terminado: progreso.terminado,
        });
        avisoGuardado = "";
      } catch {
        avisoGuardado = "No se pudo guardar el avance en el servidor: quedó guardado en esta PC.";
      }
      const aviso = overlay?.querySelector(".tutorial-aviso-guardado");
      if (aviso) aviso.textContent = avisoGuardado;
    })();
    return ultimoGuardado;
  }

  function datos() {
    return unirDatos(progreso.hechos._datos, datosApp);
  }

  // --- Navegación -----------------------------------------------------------------------------
  async function abrir({ seccion, paso, indice = false } = {}) {
    if (!cargado) await cargarProgreso();
    try {
      datosApp = (await obtenerDatos()) ?? {};
    } catch {
      datosApp = {};
    }
    if (seccion) {
      const i = indiceDe(seccion);
      if (i >= 0) progreso.paso = i;
    } else if (Number.isInteger(paso)) {
      progreso.paso = Math.min(Math.max(paso, 0), PASOS.length - 1);
    }
    indiceVisible = indice;
    construir();
    await dibujar();
    guardar();
  }

  /** Al arrancar: abre si falta configuración o si el tutorial no se terminó. */
  async function abrirSiCorresponde(estado) {
    await cargarProgreso();
    const falta = Array.isArray(estado?.falta) ? estado.falta : [];
    if (!progreso.terminado) {
      await abrir({ paso: progreso.paso });
      return true;
    }
    if (falta.length > 0) {
      const id = PASO_POR_FALTANTE[falta[0]];
      await abrir(id ? { seccion: id } : { paso: progreso.paso });
      return true;
    }
    return false;
  }

  async function irA(i) {
    progreso.paso = Math.min(Math.max(i, 0), PASOS.length - 1);
    indiceVisible = false;
    await dibujar();
    guardar();
    overlay?.querySelector(".tutorial-paso h2")?.focus();
  }

  const siguiente = () => irA(progreso.paso + 1);
  const anterior = () => irA(progreso.paso - 1);

  async function terminar() {
    progreso.terminado = true;
    await guardar();
    cerrar();
  }

  function cerrar() {
    overlay?.remove();
    overlay = null;
    globalThis.document?.body?.classList.remove("tutorial-abierto");
  }

  // --- Dibujo ---------------------------------------------------------------------------------
  function construir() {
    if (overlay) return;
    const idTitulo = idUnico("tutorial-titulo");
    overlay = h(
      "div",
      { class: "tutorial", role: "dialog", "aria-modal": "true", "aria-labelledby": idTitulo },
      h(
        "header",
        { class: "tutorial-cabecera" },
        h("strong", { id: idTitulo }, "📘 Tutorial · Asistente de configuración"),
        h(
          "div",
          { class: "tutorial-botones" },
          h(
            "button",
            { class: "boton", "data-accion": "indice", onclick: () => alternarIndice() },
            "☰ Índice",
          ),
          h(
            "button",
            { class: "boton", "data-accion": "salir", onclick: () => cerrar() },
            "Salir (seguís después)",
          ),
        ),
      ),
      h("div", { class: "tutorial-progreso" }),
      h(
        "div",
        { class: "tutorial-cuerpo" },
        h("nav", { class: "tutorial-indice", "aria-label": "Índice del tutorial" }),
        h("article", { class: "tutorial-paso" }),
      ),
      h(
        "footer",
        { class: "tutorial-pie" },
        h(
          "button",
          { class: "boton grande", "data-accion": "anterior", onclick: () => anterior() },
          "← Anterior",
        ),
        h("p", { class: "tutorial-aviso-guardado", role: "status" }),
        h(
          "button",
          {
            class: "boton primario grande",
            "data-accion": "siguiente",
            onclick: () => (progreso.paso >= PASOS.length - 1 ? terminar() : siguiente()),
          },
          "Siguiente →",
        ),
      ),
    );
    overlay.addEventListener("keydown", (ev) => {
      if (ev.key !== "Escape") return;
      const zoom = overlay.querySelector(".tutorial-zoom");
      ev.preventDefault();
      if (zoom) zoom.remove();
      else cerrar();
    });
    raiz.append(overlay);
    globalThis.document?.body?.classList.add("tutorial-abierto");
  }

  function alternarIndice() {
    indiceVisible = !indiceVisible;
    pintarIndice();
  }

  function pasoCompleto(paso) {
    const marcados = indicesMarcados(progreso.hechos[paso.id]);
    return paso.checklist.every((_, i) => marcados.includes(i));
  }

  function pintarIndice() {
    const nav = overlay.querySelector(".tutorial-indice");
    nav.hidden = !indiceVisible;
    overlay
      .querySelector('[data-accion="indice"]')
      .setAttribute("aria-expanded", String(indiceVisible));
    reemplazar(
      nav,
      h("h2", {}, "Índice"),
      PARTES.map((parte) =>
        h(
          "section",
          {},
          h("h3", {}, `Parte ${parte.numero}: ${parte.titulo}`),
          h(
            "ol",
            {},
            PASOS.map((p, i) => ({ p, i }))
              .filter(({ p }) => p.parte === parte.numero)
              .map(({ p, i }) =>
                h(
                  "li",
                  {},
                  h(
                    "button",
                    {
                      class: `enlace-paso${i === progreso.paso ? " actual" : ""}`,
                      "data-paso": p.id,
                      "aria-current": i === progreso.paso ? "step" : undefined,
                      onclick: () => irA(i),
                    },
                    `${pasoCompleto(p) ? "✅" : "☐"} ${rellenar(p.titulo, datos())}`,
                  ),
                ),
              ),
          ),
        ),
      ),
    );
  }

  async function figura(paso, d) {
    const numero = ++dibujo;
    const tieneCaptura = await existeCaptura(paso.captura);
    if (numero !== dibujo) return null; // ya se cambió de paso
    const contenido = tieneCaptura
      ? h("img", {
          src: `${CARPETA_CAPTURAS}${paso.captura}`,
          alt: `Captura: ${paso.pantalla}`,
          class: "captura",
        })
      : nodoDesdeHtml(
          ilustracion(paso.ilustracion.tipo, { ...d, ...(paso.ilustracion.datos ?? {}) }),
        );
    const boton = h(
      "button",
      {
        class: "tutorial-figura",
        "data-tipo": tieneCaptura ? "captura" : "ilustracion",
        "aria-label": "Ver la imagen más grande",
      },
      contenido,
    );
    boton.addEventListener("click", () => zoom(contenido));
    return h(
      "figure",
      {},
      boton,
      h(
        "figcaption",
        {},
        tieneCaptura
          ? "Captura real. Tocá para agrandar."
          : "Ilustración: así se ve la pantalla. Tocá para agrandar.",
      ),
    );
  }

  function zoom(contenido) {
    const copia = contenido.cloneNode(true);
    const caja = h(
      "div",
      {
        class: "tutorial-zoom",
        role: "dialog",
        "aria-modal": "true",
        "aria-label": "Imagen ampliada",
        tabindex: "-1",
      },
      h("button", { class: "boton cerrar-zoom", onclick: () => caja.remove() }, "✕ Cerrar"),
      copia,
    );
    caja.addEventListener("click", (ev) => {
      if (ev.target === caja || ev.target === copia) caja.remove();
    });
    overlay.append(caja);
    caja.focus();
  }

  function bloqueComandos(paso, d) {
    if (!paso.comandos?.length) return null;
    const textos = paso.comandos.map((c) => rellenar(c, d));
    const encontrados = new Set(paso.comandos.flatMap((c) => faltantes(c, d)));
    const faltan = ["cuit", "razon_social"].filter((c) => encontrados.has(c));
    return h(
      "div",
      { class: "comandos" },
      faltan.length
        ? h(
            "p",
            { class: "aviso" },
            `Faltan tus datos (${faltan.map((f) => (f === "cuit" ? "CUIT" : "razón social")).join(" y ")}): completalos en el paso "Tus datos" o en Configuración para que el comando salga listo.`,
          )
        : null,
      textos.map((t) => {
        const estado = h("span", { class: "copiado", role: "status" });
        return h(
          "div",
          { class: "comando" },
          h("pre", {}, h("code", {}, t)),
          h(
            "button",
            {
              class: "boton chico",
              "data-accion": "copiar",
              onclick: async () => {
                try {
                  const destino = portapapeles ?? globalThis.navigator?.clipboard;
                  if (!destino) throw new Error("Sin portapapeles");
                  await destino.writeText(t);
                  estado.textContent = "¡Copiado!";
                } catch {
                  estado.textContent = "Seleccioná el texto y apretá Ctrl+C.";
                }
              },
            },
            "📋 Copiar",
          ),
          estado,
        );
      }),
    );
  }

  function formularioDatos() {
    const actuales = progreso.hechos._datos ?? {};
    const campos = [
      ["cuit", "CUIT (11 números, sin guiones)", "numeric"],
      ["razon_social", "Razón social (como figura en ARCA)", "text"],
      ["alias", "Alias del certificado de pruebas", "text"],
      ["alias_produccion", "Alias del certificado de producción", "text"],
    ];
    return h(
      "div",
      { class: "datos-tutorial grilla-campos" },
      campos.map(([clave, etiqueta, modo]) => {
        const id = idUnico(`tutorial-${clave}`);
        const input = h("input", {
          id,
          inputmode: modo,
          autocomplete: "off",
          value: actuales[clave] ?? datosApp[clave] ?? "",
          "data-dato": clave,
        });
        input.addEventListener("change", () => {
          progreso.hechos._datos = {
            ...(progreso.hechos._datos ?? {}),
            [clave]: input.value.trim(),
          };
          guardar();
        });
        return h("div", { class: "campo" }, h("label", { for: id }, etiqueta), input);
      }),
      datosApp.cuit || datosApp.razon_social
        ? h(
            "p",
            { class: "ayuda" },
            "Lo que ya está en Configuración tiene prioridad sobre lo que escribas acá.",
          )
        : null,
    );
  }

  function checklist(paso, d) {
    if (!paso.checklist?.length) return null;
    const marcados = new Set(indicesMarcados(progreso.hechos[paso.id]));
    return h(
      "fieldset",
      { class: "checklist" },
      h("legend", {}, "Lista de verificación"),
      paso.checklist.map((item, i) => {
        const caja = h("input", { type: "checkbox", checked: marcados.has(i), "data-item": i });
        caja.addEventListener("change", () => {
          const actual = new Set(indicesMarcados(progreso.hechos[paso.id]));
          if (caja.checked) actual.add(i);
          else actual.delete(i);
          progreso.hechos[paso.id] = [...actual].sort((a, b) => a - b);
          guardar();
          if (indiceVisible) pintarIndice();
        });
        return h("label", { class: "opcion" }, caja, ` Hice esto: ${rellenar(item, d)}`);
      }),
    );
  }

  async function dibujar() {
    if (!overlay) return;
    const paso = PASOS[progreso.paso];
    const d = datos();
    const parte = PARTES.find((p) => p.numero === paso.parte);
    const total = PASOS.length;
    const actual = progreso.paso + 1;

    const relleno = h("div", { class: "relleno" });
    relleno.style.width = `${Math.round((actual / total) * 100)}%`;
    reemplazar(
      overlay.querySelector(".tutorial-progreso"),
      h(
        "div",
        {
          class: "barra-progreso",
          role: "progressbar",
          "aria-valuemin": "1",
          "aria-valuemax": String(total),
          "aria-valuenow": String(actual),
          "aria-label": "Avance del tutorial",
        },
        relleno,
      ),
      h(
        "p",
        { class: "texto-progreso" },
        `Paso ${actual} de ${total} · Parte ${parte.numero} de ${PARTES.length}: ${parte.titulo}`,
      ),
    );

    const contenedorFigura = h(
      "div",
      { class: "contenedor-figura" },
      h("p", { class: "cargando" }, "Cargando imagen…"),
    );
    reemplazar(
      overlay.querySelector(".tutorial-paso"),
      h("p", { class: "parte" }, `Parte ${parte.numero}: ${parte.titulo}`),
      h("h2", { tabindex: "-1", "data-paso": paso.id }, rellenar(paso.titulo, d)),
      paso.advertencia
        ? h(
            "div",
            { class: "advertencia", role: "note" },
            h("strong", {}, "⚠️ Importante: "),
            rellenar(paso.advertencia, d),
          )
        : null,
      paso.texto.map((t) => h("p", {}, rellenar(t, d))),
      paso.formularioDatos ? formularioDatos() : null,
      bloqueComandos(paso, d),
      contenedorFigura,
      paso.accion
        ? h(
            "button",
            {
              class: "boton",
              "data-accion": "ir",
              onclick: () => {
                alNavegar(paso.accion.ruta);
                cerrar();
              },
            },
            `${paso.accion.texto} (el tutorial queda guardado en este paso)`,
          )
        : null,
      checklist(paso, d),
    );

    const anteriorBtn = overlay.querySelector('[data-accion="anterior"]');
    const siguienteBtn = overlay.querySelector('[data-accion="siguiente"]');
    anteriorBtn.disabled = progreso.paso === 0;
    siguienteBtn.textContent = progreso.paso >= total - 1 ? "Terminar ✅" : "Siguiente →";
    overlay.querySelector(".tutorial-aviso-guardado").textContent = avisoGuardado;
    pintarIndice();

    const fig = await figura(paso, d);
    if (fig && overlay) reemplazar(contenedorFigura, fig);
  }

  return {
    abrir,
    abrirIndice: () => abrir({ indice: true }),
    abrirSiCorresponde,
    cerrar,
    siguiente,
    anterior,
    irA,
    terminar,
    cargarProgreso,
    progreso: () => progreso,
    abierto: () => Boolean(overlay),
    esperarGuardado: () => ultimoGuardado,
  };
}
