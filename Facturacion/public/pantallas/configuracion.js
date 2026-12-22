// Configuración: datos del emisor, punto de venta, papel, logo, impresora, certificados por
// ambiente y el cambio HOMOLOGACIÓN ↔ PRODUCCIÓN (con doble confirmación).

import { h, reemplazar, campo, idUnico } from "../lib/dom.js";
import { pestanas, pestanaDeLaUrl, recordarPestana } from "../lib/teclado.js";
import { fecha, pesos } from "../lib/formato.js";
import { confirmar, pedirTexto, notificar } from "../lib/dialogos.js";
import { avisoCuit, soloDigitos } from "../lib/cuit.js";
import { armarTicketPrueba } from "../ticket.js";
import { imprimirPrueba, listarImpresoras, AGENTE_POR_DEFECTO } from "../impresion.js";

export const FRASE_PRODUCCION = "Las facturas tendrán validez fiscal";
export const TAMANO_MAXIMO_LOGO = 300_000;

/** Lee un archivo como texto (certificado/clave PEM). */
export function leerComoTexto(archivo) {
  return new Promise((resolve, reject) => {
    const lector = new FileReader();
    lector.onload = () => resolve(String(lector.result));
    lector.onerror = () => reject(new Error("No se pudo leer el archivo."));
    lector.readAsText(archivo);
  });
}

/** Lee una imagen como data URL. */
export function leerComoDataUrl(archivo) {
  return new Promise((resolve, reject) => {
    const lector = new FileReader();
    lector.onload = () => resolve(String(lector.result));
    lector.onerror = () => reject(new Error("No se pudo leer la imagen."));
    lector.readAsDataURL(archivo);
  });
}

/** Descarga un archivo que vino de la API ({ blob, nombre }). */
export function descargarBlob({ blob, nombre }) {
  const url = URL.createObjectURL(blob);
  const a = h("a", { href: url, download: nombre, hidden: true });
  document.body.append(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 10_000);
}

const NOMBRE_AMBIENTE = { homologacion: "Homologación (pruebas)", produccion: "Producción" };

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  ctx.invalidarConfiguracion();
  let config;
  try {
    config = await ctx.configuracion();
  } catch (error) {
    reemplazar(
      contenedor,
      h(
        "p",
        { class: "error", role: "alert" },
        `No se pudo leer la configuración: ${error.message}`,
      ),
    );
    return;
  }

  // --- Emisor ---------------------------------------------------------------------------------
  const cuit = campo("CUIT del emisor", {
    inputmode: "numeric",
    value: config.cuit ?? "",
    autocomplete: "off",
  });
  const avisoDelCuit = h("p", { class: "aviso", role: "status" });
  cuit.input.addEventListener(
    "input",
    () => (avisoDelCuit.textContent = avisoCuit(cuit.input.value) ?? ""),
  );
  const razon = campo("Razón social", { maxlength: 200, value: config.razon_social ?? "" });
  const domicilio = campo("Domicilio comercial", { maxlength: 300, value: config.domicilio ?? "" });
  const iibb = campo("Ingresos Brutos (IIBB)", { maxlength: 50, value: config.iibb ?? "" });
  const inicio = campo("Inicio de actividades", {
    type: "date",
    value: config.inicio_actividades ?? "",
  });
  const condicion = campo("Condición frente al IVA", {
    maxlength: 100,
    value: config.condicion_iva ?? "IVA Responsable Inscripto",
  });
  const ptoVta = campo(
    "Punto de venta (número)",
    { type: "number", min: 1, max: 99998, value: config.punto_venta ?? "" },
    'El que creaste en ARCA para "Factura Electrónica - Web Services".',
  );

  // --- Papel y logo ---------------------------------------------------------------------------
  const grupoPapel = idUnico("papel");
  const papel80 = h("input", {
    type: "radio",
    name: grupoPapel,
    value: "80",
    checked: Number(config.papel_mm) !== 58,
  });
  const papel58 = h("input", {
    type: "radio",
    name: grupoPapel,
    value: "58",
    checked: Number(config.papel_mm) === 58,
  });
  let logo = config.logo ?? null;
  const vistaLogo = h("div", { class: "vista-logo" });
  const archivoLogo = campo("Logo (opcional, PNG o JPG, hasta 300 KB)", {
    type: "file",
    accept: "image/png,image/jpeg,image/gif,image/webp",
  });
  const avisoLogo = h("p", { class: "aviso", role: "status" });
  archivoLogo.input.addEventListener("change", async () => {
    const archivo = archivoLogo.input.files?.[0];
    if (!archivo) return;
    avisoLogo.textContent = "";
    if (!archivo.type.startsWith("image/")) {
      avisoLogo.textContent = "Elegí una imagen (PNG o JPG).";
      return;
    }
    const dataUrl = await leerComoDataUrl(archivo);
    if (dataUrl.length > TAMANO_MAXIMO_LOGO) {
      avisoLogo.textContent = "La imagen es muy pesada (más de 300 KB). Achicala y probá de nuevo.";
      archivoLogo.input.value = "";
      return;
    }
    logo = dataUrl;
    pintarLogo();
  });
  function pintarLogo() {
    reemplazar(
      vistaLogo,
      logo
        ? [
            h("img", { src: logo, alt: "Logo actual" }),
            h(
              "button",
              {
                type: "button",
                class: "boton chico",
                onclick: () => {
                  logo = null;
                  archivoLogo.input.value = "";
                  pintarLogo();
                },
              },
              "Quitar logo",
            ),
          ]
        : h("p", {}, "Sin logo."),
    );
  }
  pintarLogo();

  // --- Impresora ------------------------------------------------------------------------------
  const grupoModo = idUnico("impresora");
  const modoNavegador = h("input", {
    type: "radio",
    name: grupoModo,
    value: "navegador",
    checked: config.impresora_modo !== "agente",
  });
  const modoAgente = h("input", {
    type: "radio",
    name: grupoModo,
    value: "agente",
    checked: config.impresora_modo === "agente",
  });
  const agenteUrl = campo("Dirección del agente", {
    value: config.agente_url || AGENTE_POR_DEFECTO,
    maxlength: 200,
  });
  const impresoraNombre = campo(
    "Nombre de la impresora en Windows",
    { value: config.impresora_nombre ?? "", maxlength: 200 },
    "Tal cual aparece en Configuración → Impresoras y escáneres (ej.: POS-80).",
  );
  // Elegir la impresora de la lista de Windows que da el agente (sin escribir el nombre a mano).
  const estadoBusqueda = h("p", { class: "ayuda", role: "status", "data-estado": "impresoras" });
  const listaImpresoras = h("div", { class: "lista-impresoras", "data-lista": "impresoras" });
  async function buscarImpresoras() {
    reemplazar(listaImpresoras);
    // El navegador solo deja hablar con la dirección guardada (CSP): una nueva hay que guardarla antes.
    const escrita = agenteUrl.input.value.trim() || AGENTE_POR_DEFECTO;
    if (escrita !== (config.agente_url || AGENTE_POR_DEFECTO)) {
      estadoBusqueda.textContent =
        'Cambiaste la dirección del agente: tocá "Guardar" (la página se recarga) y después buscá las impresoras.';
      return;
    }
    estadoBusqueda.textContent = "Buscando impresoras…";
    try {
      const { impresoras, predeterminada } = await listarImpresoras({
        agente_url: agenteUrl.input.value.trim() || AGENTE_POR_DEFECTO,
      });
      if (impresoras.length === 0) {
        estadoBusqueda.textContent =
          "El agente funciona, pero Windows no tiene ninguna impresora instalada. Instalá el driver de la impresora térmica y buscá de nuevo.";
        return;
      }
      estadoBusqueda.textContent = "Elegí la impresora de tickets:";
      const actual = impresoraNombre.input.value.trim() || predeterminada;
      reemplazar(
        listaImpresoras,
        impresoras.map((p) =>
          h(
            "button",
            {
              type: "button",
              class: `boton${p.nombre === actual ? " primario" : ""}`,
              "data-impresora": p.nombre,
              "aria-pressed": p.nombre === actual ? "true" : "false",
              onclick: () => {
                impresoraNombre.input.value = p.nombre;
                for (const b of listaImpresoras.querySelectorAll("button")) {
                  const elegido = b.dataset.impresora === p.nombre;
                  b.classList.toggle("primario", elegido);
                  b.setAttribute("aria-pressed", elegido ? "true" : "false");
                }
                estadoBusqueda.textContent = `Elegiste "${p.nombre}". Tocá "Imprimir ticket de prueba" y después "Guardar".`;
              },
            },
            `🖨️ ${p.nombre}`,
            p.desconectada ? " (desconectada o sin papel)" : "",
          ),
        ),
      );
    } catch (error) {
      estadoBusqueda.textContent = error.agenteCaido
        ? `${error.message}. Abrilo: en la carpeta Facturacion/print-agent corré "npm install" (la primera vez) y "npm start", y tocá "Buscar impresoras" de nuevo. Para que arranque solo con Windows: clic derecho en print-agent/instalar-inicio-windows.ps1 → "Ejecutar con PowerShell" (una sola vez).`
        : `${error.message}.`;
    }
  }
  const zonaAgente = h(
    "div",
    { class: "zona-agente" },
    agenteUrl.fila,
    h(
      "div",
      { class: "acciones" },
      h(
        "button",
        {
          type: "button",
          class: "boton",
          "data-accion": "buscar-impresoras",
          onclick: buscarImpresoras,
        },
        "🔍 Buscar impresoras",
      ),
    ),
    estadoBusqueda,
    listaImpresoras,
    impresoraNombre.fila,
  );
  const actualizarModo = () => (zonaAgente.hidden = !modoAgente.checked);
  modoNavegador.addEventListener("change", actualizarModo);
  modoAgente.addEventListener("change", actualizarModo);
  actualizarModo();

  function datosFormulario() {
    return {
      cuit: soloDigitos(cuit.input.value) || null,
      razon_social: razon.input.value.trim() || null,
      domicilio: domicilio.input.value.trim() || null,
      iibb: iibb.input.value.trim() || null,
      inicio_actividades: inicio.input.value || null,
      condicion_iva: condicion.input.value.trim() || null,
      punto_venta: ptoVta.input.value ? Number(ptoVta.input.value) : null,
      papel_mm: papel58.checked ? 58 : 80,
      logo,
      impresora_modo: modoAgente.checked ? "agente" : "navegador",
      agente_url: agenteUrl.input.value.trim() || null,
      impresora_nombre: impresoraNombre.input.value.trim() || null,
      tope_identificacion: config.tope_identificacion,
    };
  }

  const errorEmisor = h("p", { class: "error", role: "alert" });
  const errorTicket = h("p", { class: "error", role: "alert" });
  // Los dos formularios (emisor; ticket e impresora) guardan toda la configuración junta.
  const guardarCon = (errorEl) => async (ev) => {
    ev.preventDefault();
    errorEmisor.textContent = "";
    errorTicket.textContent = "";
    try {
      const agenteAntes = config.agente_url || AGENTE_POR_DEFECTO;
      config = await api.put("/api/configuracion", datosFormulario());
      ctx.invalidarConfiguracion();
      // La política de seguridad (CSP) de la página solo deja conectar con el agente que tenía al
      // cargarse: con otra dirección, la página se recarga para que el navegador use la nueva.
      if ((config.agente_url || AGENTE_POR_DEFECTO) !== agenteAntes) {
        notificar(
          "Configuración guardada. Se recarga la página para usar la nueva dirección del agente.",
        );
        (ctx.recargarPagina ?? (() => globalThis.location.reload()))();
        return;
      }
      await ctx.recargarEstado();
      notificar("Configuración guardada.");
    } catch (error) {
      errorEl.textContent = error.message;
    }
  };
  const formEmisor = h(
    "form",
    { class: "tarjeta", novalidate: true, onsubmit: guardarCon(errorEmisor) },
    h("h2", { id: "seccion-emisor" }, "1. Datos del emisor"),
    h(
      "div",
      { class: "grilla-campos" },
      h("div", {}, cuit.fila, avisoDelCuit),
      razon.fila,
      domicilio.fila,
      iibb.fila,
      inicio.fila,
      condicion.fila,
      ptoVta.fila,
    ),
    tope(config),
    errorEmisor,
    h(
      "div",
      { class: "acciones" },
      h("button", { type: "submit", class: "boton primario" }, "Guardar"),
    ),
  );
  const formTicket = h(
    "form",
    { class: "tarjeta", novalidate: true, onsubmit: guardarCon(errorTicket) },
    h("h2", {}, "2. Ticket"),
    h(
      "fieldset",
      {},
      h("legend", {}, "Ancho del papel"),
      h("label", { class: "opcion" }, papel80, " 80 mm (el más común)"),
      h("label", { class: "opcion" }, papel58, " 58 mm"),
    ),
    archivoLogo.fila,
    avisoLogo,
    vistaLogo,
    h("h2", {}, "3. Impresora"),
    h(
      "fieldset",
      {},
      h("legend", {}, "¿Cómo imprimo?"),
      h(
        "label",
        { class: "opcion" },
        modoNavegador,
        " Opción A: con el navegador (driver de Windows). Recomendada.",
      ),
      h(
        "label",
        { class: "opcion" },
        modoAgente,
        " Opción B: con el agente de impresión (ESC/POS directo).",
      ),
    ),
    zonaAgente,
    errorTicket,
    h(
      "div",
      { class: "acciones" },
      h(
        "button",
        {
          type: "button",
          class: "boton",
          onclick: async () => {
            try {
              const datos = datosFormulario();
              const { aviso } = await imprimirPrueba(armarTicketPrueba(datos), datos);
              notificar(
                aviso ?? "Ticket de prueba enviado a la impresora.",
                aviso ? "aviso" : "ok",
              );
            } catch (error) {
              notificar(`No se pudo imprimir: ${error.message}`, "error");
            }
          },
        },
        "🖨️ Imprimir ticket de prueba",
      ),
      h("button", { type: "submit", class: "boton primario" }, "Guardar"),
    ),
  );

  // --- Certificados ---------------------------------------------------------------------------
  const zonaCertificados = h("section", {
    class: "tarjeta",
    "aria-labelledby": "titulo-certificados",
  });

  async function pintarCertificados() {
    let estados;
    try {
      estados = await api.get("/api/certificados");
    } catch (error) {
      reemplazar(
        zonaCertificados,
        h("h2", { id: "titulo-certificados" }, "4. Certificados de ARCA"),
        h("p", { class: "error" }, error.message),
      );
      return;
    }
    reemplazar(
      zonaCertificados,
      h("h2", { id: "titulo-certificados" }, "4. Certificados de ARCA"),
      h(
        "div",
        { class: "advertencia", role: "note" },
        h("strong", {}, "⚠️ Importante: "),
        "la clave privada (.key) es como la llave de tu firma. No se la mandes NUNCA a nadie (ni por WhatsApp ni por mail) y guardá una copia de seguridad en un pendrive o en tu gestor de contraseñas. Si se pierde, hay que pedir un certificado nuevo en ARCA.",
      ),
      h(
        "div",
        { class: "dos-columnas" },
        tarjetaCertificado("homologacion", estados?.homologacion),
        tarjetaCertificado("produccion", estados?.produccion),
      ),
    );
  }

  function tarjetaCertificado(ambiente, est = {}) {
    est = est ?? {};
    const alias = campo("Alias del certificado (un nombre corto, sin espacios)", {
      value: est.alias ?? (ambiente === "produccion" ? "facturacionvtv" : "facturacionvtvprueba"),
      maxlength: 50,
      autocomplete: "off",
    });
    const zonaCsr = h("div", { class: "zona-csr" });
    const archivoCrt = campo("Certificado (.crt) que descargaste de ARCA", {
      type: "file",
      accept: ".crt,.pem,.cer,text/plain",
    });
    const archivoKey = campo("Clave (.key) — solo si NO la generaste con esta app", {
      type: "file",
      accept: ".key,.pem,text/plain",
    });
    const errorCert = h("p", { class: "error", role: "alert" });

    const descargar = (archivo) => async () => {
      try {
        descargarBlob(
          await api.descargar(`/api/certificados/${ambiente}/${archivo}`, `${ambiente}-${archivo}`),
        );
      } catch (error) {
        notificar(`No se pudo descargar: ${error.message}`, "error");
      }
    };

    function mostrarCsr(csr) {
      const area = h(
        "textarea",
        { readonly: true, rows: 6, "aria-label": "Pedido de certificado (CSR)", class: "codigo" },
        csr,
      );
      reemplazar(
        zonaCsr,
        h("p", {}, "Este es el pedido (CSR). Copialo y pegalo en ARCA (ver el tutorial)."),
        area,
        h(
          "div",
          { class: "acciones" },
          h("button", { type: "button", class: "boton", onclick: () => copiar(csr) }, "📋 Copiar"),
          h(
            "button",
            { type: "button", class: "boton", onclick: descargar("pedido.csr") },
            "⬇️ Descargar pedido.csr",
          ),
          h(
            "button",
            { type: "button", class: "boton", onclick: descargar("clave.key") },
            "⬇️ Descargar clave.key (copia de seguridad)",
          ),
        ),
      );
    }

    const estadoTexto = [
      est.clave_generada ? "✅ Clave privada generada" : "☐ Falta generar la clave privada",
      est.csr ? "✅ Pedido (CSR) listo" : "☐ Falta el pedido (CSR)",
      est.certificado
        ? `✅ Certificado cargado${est.cuit ? ` (CUIT ${est.cuit})` : ""}${est.vence ? `, vence el ${fecha(est.vence)}` : ""}`
        : "☐ Falta subir el certificado (.crt)",
    ];

    const tarjeta = h(
      "article",
      { class: `tarjeta-cert ${ambiente}` },
      h("h3", {}, NOMBRE_AMBIENTE[ambiente]),
      h(
        "ul",
        { class: "lista-estado" },
        estadoTexto.map((t) => h("li", {}, t)),
      ),
      h("h4", {}, "Paso 1: generar la clave y el pedido"),
      alias.fila,
      h(
        "button",
        {
          type: "button",
          class: "boton primario",
          onclick: async () => {
            errorCert.textContent = "";
            if (!/^[A-Za-z0-9]{1,50}$/.test(alias.input.value.trim())) {
              errorCert.textContent =
                "El alias va sin espacios ni símbolos (solo letras y números).";
              return;
            }
            if (est.clave_generada) {
              const ok = await confirmar(
                "Ya hay una clave para este ambiente. Si generás otra, el certificado que pediste con la anterior deja de servir. ¿Generar una nueva?",
                { titulo: "Generar otra clave", si: "Sí, generar otra", peligro: true },
              );
              if (!ok) return;
            }
            try {
              const r = await api.post("/api/certificados/generar", {
                ambiente,
                alias: alias.input.value.trim(),
              });
              notificar("Clave y pedido generados. Descargá la copia de seguridad de la clave.");
              await pintarCertificados();
              // Se vuelve a mostrar el CSR en la tarjeta nueva.
              zonaCertificados
                .querySelector(`.tarjeta-cert.${ambiente}`)
                ?.dispatchEvent(new CustomEvent("csr", { detail: r.csr }));
            } catch (error) {
              errorCert.textContent = error.message;
            }
          },
        },
        est.clave_generada ? "Generar otra clave y pedido" : "Generar clave y pedido (CSR)",
      ),
      est.csr
        ? h(
            "div",
            { class: "acciones" },
            h(
              "button",
              { type: "button", class: "boton", onclick: descargar("pedido.csr") },
              "⬇️ Descargar pedido.csr",
            ),
            h(
              "button",
              { type: "button", class: "boton", onclick: descargar("clave.key") },
              "⬇️ Descargar clave.key (copia de seguridad)",
            ),
          )
        : null,
      zonaCsr,
      h("h4", {}, "Paso 2: subir el certificado de ARCA"),
      archivoCrt.fila,
      archivoKey.fila,
      errorCert,
      h(
        "button",
        {
          type: "button",
          class: "boton primario",
          onclick: async () => {
            errorCert.textContent = "";
            const crt = archivoCrt.input.files?.[0];
            if (!crt) {
              errorCert.textContent = "Elegí el archivo .crt que descargaste de ARCA.";
              return;
            }
            try {
              const certificado = await leerComoTexto(crt);
              const key = archivoKey.input.files?.[0];
              const cuerpo = { ambiente, certificado };
              if (key) cuerpo.clave = await leerComoTexto(key);
              await api.post("/api/certificados/subir", cuerpo);
              notificar('Certificado cargado. Ahora andá a Verificar y tocá "Verificar todo".');
              await ctx.recargarEstado();
              await pintarCertificados();
            } catch (error) {
              errorCert.textContent = error.message;
            }
          },
        },
        "Subir certificado",
      ),
    );
    tarjeta.addEventListener("csr", (ev) => mostrarCsr(ev.detail));
    return tarjeta;
  }

  // --- Modo -----------------------------------------------------------------------------------
  const zonaModo = h("section", { class: "tarjeta", "aria-labelledby": "titulo-modo" });
  function pintarModo() {
    const produccion = config.ambiente === "produccion";
    reemplazar(
      zonaModo,
      h("h2", { id: "titulo-modo" }, "5. Modo de trabajo"),
      h(
        "p",
        {},
        "Ahora estás en ",
        h(
          "strong",
          { class: `modo ${produccion ? "produccion" : "homologacion"}` },
          produccion ? "✅ PRODUCCIÓN" : "🧪 HOMOLOGACIÓN (pruebas)",
        ),
        produccion
          ? ": las facturas tienen validez fiscal."
          : ": las facturas son de prueba y no valen.",
      ),
      produccion
        ? h(
            "button",
            { type: "button", class: "boton", onclick: volverAHomologacion },
            "Volver a homologación (pruebas)",
          )
        : h(
            "button",
            { type: "button", class: "boton peligro grande", onclick: pasarAProduccion },
            "Pasar a PRODUCCIÓN",
          ),
    );
  }

  async function pasarAProduccion() {
    const primero = await confirmar(
      [
        `${FRASE_PRODUCCION}. ¿Continuar?`,
        'Antes: cargá el certificado de producción, revisá el punto de venta y corré "Verificar todo".',
      ],
      { titulo: "Pasar a PRODUCCIÓN", si: "Sí, continuar", peligro: true },
    );
    if (!primero) return;
    const frase = await pedirTexto([`Para confirmar, escribí exactamente: "${FRASE_PRODUCCION}"`], {
      titulo: "Segunda confirmación",
      etiqueta: "Frase de confirmación",
      si: "Pasar a PRODUCCIÓN",
      validar: (t) =>
        t.trim() === FRASE_PRODUCCION ? null : `Tiene que decir exactamente: ${FRASE_PRODUCCION}`,
    });
    if (frase === null) return;
    try {
      config = await api.post("/api/configuracion/ambiente", {
        ambiente: "produccion",
        confirmacion: frase.trim(),
      });
      ctx.invalidarConfiguracion();
      await ctx.recargarEstado();
      notificar('Listo: estás en PRODUCCIÓN. Corré "Verificar todo" de nuevo.');
      pintarModo();
    } catch (error) {
      notificar(error.message, "error");
    }
  }

  async function volverAHomologacion() {
    const ok = await confirmar(
      "Vas a volver al modo de pruebas: las facturas que emitas no van a tener validez fiscal.",
      {
        titulo: "Volver a homologación",
        si: "Sí, volver a pruebas",
      },
    );
    if (!ok) return;
    try {
      config = await api.post("/api/configuracion/ambiente", {
        ambiente: "homologacion",
        confirmacion: null,
      });
      ctx.invalidarConfiguracion();
      await ctx.recargarEstado();
      notificar("Volviste a HOMOLOGACIÓN (pruebas).");
      pintarModo();
    } catch (error) {
      notificar(error.message, "error");
    }
  }

  // Pestañas: cada parte entra entera en la pantalla (←/→ para cambiar).
  const vista = pestanas(
    [
      { id: "emisor", titulo: "1. Emisor", contenido: formEmisor },
      { id: "ticket", titulo: "2–3. Ticket e impresora", contenido: formTicket },
      { id: "certificados", titulo: "4. Certificados", contenido: zonaCertificados },
      { id: "modo", titulo: "5. Modo de trabajo", contenido: zonaModo },
    ],
    {
      etiqueta: "Partes de la configuración",
      inicial: pestanaDeLaUrl(),
      alCambiar: recordarPestana,
    },
  );
  contenedor.classList.add("ocupa-alto");
  reemplazar(contenedor, vista.elemento);
  pintarModo();
  await pintarCertificados();
}

function tope(config) {
  if (!config.tope_identificacion) return null;
  return h(
    "p",
    { class: "ayuda" },
    `Desde ${pesos(config.tope_identificacion)} por factura hay que identificar al cliente (RG 5700/2025).`,
  );
}

export async function copiar(texto) {
  try {
    await navigator.clipboard.writeText(texto);
    notificar("Copiado.");
  } catch {
    notificar("No se pudo copiar solo: seleccioná el texto y apretá Ctrl+C.", "aviso");
  }
}
