// "Conectar con ARCA": asistente corto que deja al emisor facturando sin conocer el SDK ni ARCA.
// 1. CUIT → 2. pedido de certificado (CSR) + qué hacer en ARCA → 3. cargar el certificado
// (pegado o archivo) → 4. probar la conexión: la app trae del padrón razón social, domicilio y
// condición y los puntos de venta, el admin confirma → 5. factura de prueba (homologación).
// Todo lo valida el servidor/BD; acá solo se guía. Solo un admin configura (403 del servidor).

import { h, reemplazar, campo } from "../lib/dom.js";
import { notificar } from "../lib/dialogos.js";
import { avisoCuit, cuitValido, formatearCuit, soloDigitos } from "../lib/cuit.js";
import { fecha, nombreComprobante } from "../lib/formato.js";
import {
  PASOS_CONEXION,
  aliasPropuesto,
  aliasValido,
  conectado,
  pasoInicial,
  pasosEnArca,
  revisarCertificado,
} from "../lib/conexion.js";
import { copiar, descargarBlob, leerComoTexto } from "./configuracion.js";

const NOMBRE_AMBIENTE = {
  homologacion: "homologación (pruebas, sin validez fiscal)",
  produccion: "PRODUCCIÓN (facturas reales)",
};

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  let config;
  let certificados;
  let paso = 1;
  let csr = null;
  let prueba = null; // resultado de POST /api/conexion/probar

  async function leer() {
    ctx.invalidarConfiguracion();
    [config, certificados] = await Promise.all([ctx.configuracion(), api.get("/api/certificados")]);
  }
  const ambiente = () => config.ambiente ?? "homologacion";
  const cert = () => certificados?.[ambiente()] ?? {};

  try {
    await leer();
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
  // Ya conectado y con los datos completos: directo al final (prueba / ir a facturar).
  paso = conectado({ config, certificado: cert() })
    ? 5
    : pasoInicial({ config, certificado: cert() });

  const zona = h("div", { class: "conectar" });
  reemplazar(contenedor, zona);

  function irA(n) {
    paso = n;
    dibujar();
    zona.querySelector("h2")?.focus();
  }

  function progreso() {
    return h(
      "ol",
      { class: "conectar-pasos", "aria-label": "Pasos para conectar con ARCA" },
      PASOS_CONEXION.map((p) =>
        h(
          "li",
          {
            class: p.numero === paso ? "actual" : p.numero < paso ? "hecho" : "",
            "aria-current": p.numero === paso ? "step" : null,
          },
          h("span", { class: "conectar-numero" }, p.numero < paso ? "✓" : String(p.numero)),
          " ",
          p.titulo,
        ),
      ),
    );
  }

  function titulo(texto) {
    return h("h2", { tabindex: "-1" }, `Paso ${paso} de ${PASOS_CONEXION.length}: ${texto}`);
  }

  const volver = (n) =>
    h(
      "button",
      { type: "button", class: "boton", "data-accion": "volver", onclick: () => irA(n) },
      "← Volver",
    );

  // --- Paso 1: CUIT ---------------------------------------------------------------------------
  function paso1() {
    const cuit = campo(
      "CUIT del emisor (el de quien factura)",
      {
        value: config.cuit ? formatearCuit(config.cuit) : "",
        inputmode: "numeric",
        autocomplete: "off",
        maxlength: 13,
        "data-campo": "cuit",
      },
      "11 números, con o sin guiones. Es el CUIT con el que entrás a ARCA.",
    );
    const error = h("p", { class: "error", role: "alert" });
    cuit.input.addEventListener("input", () => {
      error.textContent = avisoCuit(cuit.input.value) ?? "";
    });
    return h(
      "form",
      {
        class: "tarjeta",
        onsubmit: async (ev) => {
          ev.preventDefault();
          const valor = soloDigitos(cuit.input.value);
          if (!cuitValido(valor)) {
            error.textContent = avisoCuit(valor) ?? "Ingresá el CUIT.";
            return;
          }
          try {
            if (valor !== config.cuit) await api.put("/api/configuracion", { cuit: valor });
            await leer();
            irA(Math.max(2, pasoInicial({ config, certificado: cert() })));
          } catch (e) {
            error.textContent = e.message;
          }
        },
      },
      titulo("Tu CUIT"),
      h(
        "p",
        {},
        "Para facturar, ARCA tiene que reconocer a este programa. Se hace una sola vez con un ",
        h("strong", {}, "certificado"),
        ": la app lo pide, vos lo aprobás en ARCA con tu clave fiscal y la app lo usa para facturar sola.",
      ),
      h(
        "p",
        { class: "ayuda" },
        `Ahora estás en ${NOMBRE_AMBIENTE[ambiente()]}.`,
        ambiente() === "homologacion"
          ? " Primero se prueba acá; para facturar de verdad se repite con el certificado de producción (Configuración → Modo de trabajo)."
          : "",
      ),
      cuit.fila,
      error,
      h(
        "div",
        { class: "acciones" },
        h("button", { type: "submit", class: "boton primario grande" }, "Siguiente →"),
      ),
    );
  }

  // --- Paso 2: pedido de certificado + ARCA ----------------------------------------------------
  function paso2() {
    const c = cert();
    const alias = campo(
      "Nombre del certificado (alias)",
      {
        value: c.alias || aliasPropuesto(ambiente(), config.cuit),
        maxlength: 50,
        autocomplete: "off",
        "data-campo": "alias",
      },
      "Solo letras y números, sin espacios. Es el nombre con el que lo vas a ver en ARCA.",
    );
    const error = h("p", { class: "error", role: "alert" });
    const zonaCsr = h("div", { class: "zona-csr" });

    const descargar = (archivo) => async () => {
      try {
        descargarBlob(
          await api.descargar(
            `/api/certificados/${ambiente()}/${archivo}`,
            `${ambiente()}-${archivo}`,
          ),
        );
      } catch (e) {
        notificar(`No se pudo descargar: ${e.message}`, "error");
      }
    };

    function mostrarCsr() {
      if (!csr && !c.csr) {
        reemplazar(zonaCsr);
        return;
      }
      reemplazar(
        zonaCsr,
        csr
          ? h(
              "textarea",
              {
                readonly: true,
                rows: 6,
                class: "codigo",
                "aria-label": "Pedido de certificado (CSR)",
                "data-campo": "csr",
              },
              csr,
            )
          : h("p", {}, "✅ El pedido ya está generado."),
        h(
          "div",
          { class: "acciones" },
          csr
            ? h(
                "button",
                { type: "button", class: "boton primario", onclick: () => copiar(csr) },
                "📋 Copiar el pedido",
              )
            : null,
          h(
            "button",
            { type: "button", class: "boton", onclick: descargar("pedido.csr") },
            "⬇️ Descargar pedido.csr",
          ),
          h(
            "button",
            { type: "button", class: "boton", onclick: descargar("clave.key") },
            "⬇️ Copia de seguridad de la clave",
          ),
        ),
        h(
          "p",
          { class: "advertencia", role: "note" },
          "⚠️ Guardá la copia de seguridad de la clave en un pendrive. No se la mandes nunca a nadie: es tu firma.",
        ),
        enArca(alias.input.value.trim()),
        h(
          "div",
          { class: "acciones" },
          volver(1),
          h(
            "button",
            {
              type: "button",
              class: "boton primario grande",
              "data-accion": "ya-tengo",
              onclick: () => irA(3),
            },
            "Ya tengo el certificado →",
          ),
        ),
      );
    }

    const generar = h(
      "button",
      {
        type: "button",
        class: c.csr ? "boton" : "boton primario grande",
        "data-accion": "generar",
        onclick: async () => {
          error.textContent = "";
          const valor = alias.input.value.trim();
          if (!aliasValido(valor)) {
            error.textContent = "El alias va sin espacios ni símbolos (solo letras y números).";
            return;
          }
          generar.disabled = true;
          try {
            ({ csr } = await api.post("/api/certificados/generar", {
              ambiente: ambiente(),
              alias: valor,
            }));
            await leer();
            notificar("Pedido listo. Copialo y seguí los pasos en ARCA.");
            mostrarCsr();
          } catch (e) {
            error.textContent = e.message;
          } finally {
            generar.disabled = false;
          }
        },
      },
      c.csr ? "Generar un pedido nuevo" : "Generar el pedido",
    );

    mostrarCsr();
    return h(
      "section",
      { class: "tarjeta" },
      titulo("Pedí el certificado en ARCA"),
      h(
        "p",
        {},
        "La app genera una clave (queda guardada en esta PC) y un pedido para ARCA. Copiá el pedido y seguí los pasos en ARCA.",
      ),
      c.csr && !csr
        ? h(
            "p",
            { class: "ayuda" },
            "Si generás un pedido nuevo, el certificado que hayas pedido con el anterior deja de servir.",
          )
        : null,
      alias.fila,
      error,
      h("div", { class: "acciones" }, generar),
      zonaCsr,
      c.csr || csr ? null : h("div", { class: "acciones" }, volver(1)),
    );
  }

  function enArca(alias) {
    const { pasos, seccion } = pasosEnArca(ambiente(), { alias });
    return h(
      "div",
      { class: "en-arca" },
      h("h3", {}, "Ahora, en ARCA:"),
      h(
        "ol",
        { class: "lista-arca" },
        pasos.map((p) =>
          h(
            "li",
            {},
            p.texto,
            p.enlace
              ? [
                  " ",
                  h(
                    "a",
                    { href: p.enlace, target: "_blank", rel: "noopener noreferrer" },
                    "Abrir ARCA ↗",
                  ),
                ]
              : null,
            p.detalle ? h("p", { class: "ayuda" }, p.detalle) : null,
          ),
        ),
      ),
      h(
        "button",
        { type: "button", class: "boton", onclick: () => ctx.ayuda(seccion) },
        "📘 Ver los pasos con imágenes",
      ),
    );
  }

  // --- Paso 3: cargar el certificado -------------------------------------------------------------
  function paso3() {
    const texto = campo(
      "Pegá acá el certificado que te dio ARCA",
      {
        etiqueta: "textarea",
        rows: 8,
        class: "codigo",
        spellcheck: "false",
        placeholder: "-----BEGIN CERTIFICATE-----\n…\n-----END CERTIFICATE-----",
        "data-campo": "certificado",
      },
      ambiente() === "produccion"
        ? "O elegí el archivo .crt que descargaste de ARCA."
        : "En WSASS aparece debajo del pedido: copialo entero, con las líneas BEGIN y END.",
    );
    const archivo = campo("…o elegí el archivo .crt", {
      type: "file",
      accept: ".crt,.pem,.cer,text/plain",
    });
    archivo.input.addEventListener("change", async () => {
      const f = archivo.input.files?.[0];
      if (!f) return;
      try {
        texto.input.value = await leerComoTexto(f);
      } catch (e) {
        error.textContent = e.message;
      }
    });
    const error = h("p", { class: "error", role: "alert" });
    const subir = h(
      "button",
      { type: "submit", class: "boton primario grande" },
      "Cargar y probar →",
    );
    return h(
      "form",
      {
        class: "tarjeta",
        onsubmit: async (ev) => {
          ev.preventDefault();
          error.textContent = "";
          const r = revisarCertificado(texto.input.value);
          if (r.error) {
            error.textContent = r.error;
            return;
          }
          subir.disabled = true;
          try {
            await api.post("/api/certificados/subir", {
              ambiente: ambiente(),
              certificado: r.certificado,
            });
            await leer();
            await ctx.recargarEstado();
            notificar("Certificado cargado. Probando la conexión con ARCA…");
            irA(4);
          } catch (e) {
            error.textContent = e.message;
          } finally {
            subir.disabled = false;
          }
        },
      },
      titulo("Cargá el certificado"),
      texto.fila,
      archivo.fila,
      error,
      h("div", { class: "acciones" }, volver(2), subir),
    );
  }

  // --- Paso 4: probar y confirmar los datos ------------------------------------------------------
  function paso4() {
    const tarjeta = h(
      "section",
      { class: "tarjeta" },
      titulo("Probá la conexión y confirmá tus datos"),
    );
    const resultado = h("div", { class: "conectar-resultado", "aria-live": "polite" });
    tarjeta.append(resultado);

    async function probar() {
      reemplazar(resultado, h("p", { class: "cargando", role: "status" }, "Conectando con ARCA…"));
      try {
        prueba = await api.post("/api/conexion/probar");
      } catch (e) {
        prueba = null;
        reemplazar(
          resultado,
          h("p", { class: "error", role: "alert" }, e.message),
          h(
            "div",
            { class: "acciones" },
            volver(3),
            h(
              "button",
              { type: "button", class: "boton primario", onclick: probar },
              "Probar de nuevo",
            ),
          ),
        );
        return;
      }
      pintarResultado();
    }

    function pintarResultado() {
      const a = prueba.autenticacion;
      if (!a?.ok) {
        reemplazar(
          resultado,
          h(
            "div",
            { class: "chequeo mal", role: "alert", "data-estado": "sin-conexion" },
            h("p", {}, h("strong", {}, "❌ ARCA todavía no acepta el certificado")),
            h("p", {}, a?.detalle ?? ""),
            a?.solucion ? h("p", {}, h("strong", {}, "Qué hacer: "), a.solucion) : null,
          ),
          enArca(cert().alias),
          h(
            "div",
            { class: "acciones" },
            volver(3),
            h(
              "button",
              { type: "button", class: "boton primario", onclick: probar },
              "Probar de nuevo",
            ),
          ),
        );
        return;
      }
      reemplazar(
        resultado,
        h(
          "div",
          { class: "chequeo ok", "data-estado": "conectado" },
          h("p", {}, h("strong", {}, "✅ Conectado con ARCA")),
          h("p", {}, a.detalle),
        ),
        formularioEmisor(),
      );
    }

    probar();
    return tarjeta;
  }

  function formularioEmisor() {
    const e = prueba.emisor ?? {};
    const valor = (actual, propuesto) => (actual ? actual : (propuesto ?? ""));
    const razon = campo("Razón social", {
      value: valor(config.razon_social, e.razon_social),
      maxlength: 200,
      required: true,
      "data-campo": "razon_social",
    });
    const domicilio = campo("Domicilio comercial", {
      value: valor(config.domicilio, e.domicilio),
      maxlength: 300,
      required: true,
      "data-campo": "domicilio",
    });
    const condicion = campo("Condición frente al IVA", {
      value: valor(e.condicion_iva, config.condicion_iva ?? "IVA Responsable Inscripto"),
      maxlength: 100,
      required: true,
      "data-campo": "condicion_iva",
    });
    const inicio = campo(
      "Inicio de actividades",
      {
        type: "date",
        value: config.inicio_actividades ?? "",
        required: true,
        "data-campo": "inicio_actividades",
      },
      "Figura en tu constancia de inscripción de ARCA. Va impreso en cada factura.",
    );
    const iibb = campo("Ingresos Brutos (opcional)", {
      value: config.iibb ?? "",
      maxlength: 50,
      "data-campo": "iibb",
    });
    const habilitados = (prueba.puntos_venta ?? []).filter((p) => p.habilitado);
    const propuesto = config.punto_venta ?? prueba.punto_sugerido ?? "";
    const punto =
      habilitados.length > 0
        ? campo("Punto de venta (Web Services)", {
            etiqueta: "select",
            opciones: habilitados.map((p) => [p.nro, `${p.nro}${p.tipo ? ` · ${p.tipo}` : ""}`]),
            "data-campo": "punto_venta",
          })
        : campo(
            "Punto de venta",
            {
              type: "number",
              min: 1,
              max: 99998,
              value: propuesto,
              required: true,
              "data-campo": "punto_venta",
            },
            ambiente() === "produccion"
              ? 'El número del punto de venta "Factura Electrónica - Web Services" que creaste en ARCA.'
              : null,
          );
    if (habilitados.length > 0 && propuesto) punto.input.value = String(propuesto);
    const error = h("p", { class: "error", role: "alert" });
    const guardar = h(
      "button",
      { type: "submit", class: "boton primario grande" },
      ambiente() === "homologacion" ? "Guardar y seguir →" : "Guardar y terminar",
    );

    return h(
      "form",
      {
        class: "conectar-emisor",
        onsubmit: async (ev) => {
          ev.preventDefault();
          error.textContent = "";
          const pv = Number(punto.input.value);
          if (!Number.isInteger(pv) || pv < 1 || pv > 99998) {
            error.textContent = "Elegí el punto de venta (un número entre 1 y 99998).";
            return;
          }
          if (!inicio.input.value) {
            error.textContent = "Ingresá la fecha de inicio de actividades.";
            return;
          }
          guardar.disabled = true;
          try {
            await api.put("/api/configuracion", {
              razon_social: razon.input.value.trim(),
              domicilio: domicilio.input.value.trim(),
              condicion_iva: condicion.input.value.trim(),
              inicio_actividades: inicio.input.value,
              iibb: iibb.input.value.trim() || null,
              punto_venta: pv,
            });
            await leer();
            await ctx.recargarEstado();
            irA(5);
          } catch (e2) {
            error.textContent = e2.message;
          } finally {
            guardar.disabled = false;
          }
        },
      },
      h("h3", {}, "Tus datos para las facturas"),
      prueba.emisor
        ? h("p", { class: "ayuda" }, "Los trajimos de ARCA: revisalos y completá lo que falta.")
        : null,
      prueba.aviso_emisor
        ? h(
            "p",
            { class: "advertencia", role: "note", "data-aviso": "emisor" },
            prueba.aviso_emisor,
          )
        : null,
      razon.fila,
      domicilio.fila,
      condicion.fila,
      inicio.fila,
      iibb.fila,
      punto.fila,
      prueba.aviso_puntos
        ? h("p", { class: "ayuda", "data-aviso": "puntos" }, prueba.aviso_puntos)
        : null,
      error,
      h("div", { class: "acciones" }, guardar),
    );
  }

  // --- Paso 5: factura de prueba / listo ---------------------------------------------------------
  function paso5() {
    const listo = h(
      "div",
      { class: "acciones" },
      h(
        "button",
        { type: "button", class: "boton primario grande", onclick: () => ctx.irA("ventas") },
        "Ir a facturar →",
      ),
      h(
        "button",
        { type: "button", class: "boton", "data-accion": "probar-de-nuevo", onclick: () => irA(4) },
        "Probar la conexión de nuevo",
      ),
      h(
        "button",
        { type: "button", class: "boton", onclick: () => ctx.irA("verificar") },
        "Verificar todo",
      ),
    );
    if (ambiente() === "produccion") {
      return h(
        "section",
        { class: "tarjeta" },
        titulo("¡Listo!"),
        h(
          "p",
          { "data-estado": "listo" },
          "✅ Ya podés facturar en PRODUCCIÓN: las facturas tienen validez fiscal.",
        ),
        listo,
      );
    }
    const resultado = h("div", { "aria-live": "polite" });
    const emitir = h(
      "button",
      {
        type: "button",
        class: "boton primario grande",
        "data-accion": "factura-prueba",
        onclick: async () => {
          emitir.disabled = true;
          reemplazar(
            resultado,
            h("p", { class: "cargando", role: "status" }, "Pidiendo el CAE a ARCA…"),
          );
          try {
            const { emision } = await api.post("/api/facturas/prueba", { clase: "B" });
            if (emision.estado === "autorizada") {
              reemplazar(
                resultado,
                h(
                  "div",
                  { class: "chequeo ok", "data-estado": "prueba-autorizada" },
                  h("p", {}, h("strong", {}, `✅ ${nombreComprobante(emision)} autorizada`)),
                  h("p", {}, `CAE ${emision.cae}, vence el ${fecha(emision.cae_vto)}.`),
                  h(
                    "p",
                    {},
                    "La conexión funciona de punta a punta. Esta factura es de prueba: no tiene validez fiscal.",
                  ),
                ),
              );
            } else {
              reemplazar(
                resultado,
                h(
                  "div",
                  { class: "chequeo mal", role: "alert" },
                  h("p", {}, h("strong", {}, "❌ ARCA no autorizó la factura de prueba")),
                  h("p", {}, emision.mensaje ?? ""),
                  emision.explicacion ? h("p", {}, emision.explicacion) : null,
                ),
              );
            }
          } catch (e) {
            reemplazar(resultado, h("p", { class: "error", role: "alert" }, e.message));
          } finally {
            emitir.disabled = false;
          }
        },
      },
      "Emitir una Factura B de prueba ($ 121)",
    );
    return h(
      "section",
      { class: "tarjeta" },
      titulo("Factura de prueba"),
      h("p", { "data-estado": "listo" }, "✅ El programa ya está conectado con ARCA."),
      h(
        "p",
        {},
        "Para confirmar que todo anda, emití una factura de prueba: ARCA la autoriza con un CAE, pero en homologación no tiene validez fiscal.",
      ),
      h("div", { class: "acciones" }, emitir),
      resultado,
      listo,
      h(
        "p",
        { class: "ayuda" },
        "Cuando quieras facturar de verdad: Configuración → Modo de trabajo → Pasar a PRODUCCIÓN, y repetí este asistente con el certificado de producción.",
      ),
    );
  }

  function dibujar() {
    const cuerpo = { 1: paso1, 2: paso2, 3: paso3, 4: paso4, 5: paso5 }[paso]();
    reemplazar(
      zona,
      progreso(),
      h(
        "p",
        { class: "ayuda" },
        `CUIT ${config.cuit ? formatearCuit(config.cuit) : "sin cargar"} · ${NOMBRE_AMBIENTE[ambiente()]}`,
      ),
      cuerpo,
    );
  }

  dibujar();
}
