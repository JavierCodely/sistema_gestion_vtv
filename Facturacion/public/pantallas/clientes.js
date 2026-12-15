// Clientes: búsqueda, alta y edición. "Buscar en ARCA" completa los datos desde el padrón.

import { h, reemplazar, campo } from "../lib/dom.js";
import { consulta } from "../lib/api.js";
import { notificar } from "../lib/dialogos.js";
import { avisoCuit, avisoDni, soloDigitos, cuitValido, textoDocumento } from "../lib/cuit.js";
import { CONDICIONES_IVA, TIPOS_DOC, nombreCondicionIva } from "../lib/iva.js";

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  let clientes = [];
  let siguiente = null;

  const buscar = campo("Buscar por nombre, CUIT o DNI", { type: "search", autocomplete: "off" });
  const estadoLista = h("p", { role: "status" });
  const cuerpo = h("tbody");
  const verMas = h(
    "button",
    { class: "boton", hidden: true, onclick: () => cargar(false) },
    "Ver más",
  );
  const zonaFormulario = h("section", { class: "zona-formulario", "aria-live": "polite" });
  let temporizador = null;
  buscar.input.addEventListener("input", () => {
    clearTimeout(temporizador);
    temporizador = setTimeout(() => cargar(true), 300);
  });

  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    h(
      "p",
      { class: "intro" },
      "Los clientes son las personas o empresas a las que les hacés factura con nombre (Factura A, o B con DNI/CUIT).",
    ),
    h(
      "div",
      { class: "filtros tarjeta" },
      buscar.fila,
      h(
        "button",
        { class: "boton primario", onclick: () => abrirFormulario(null) },
        "➕ Nuevo cliente",
      ),
    ),
    zonaFormulario,
    estadoLista,
    h(
      "div",
      { class: "contenedor-tabla llena" },
      h(
        "table",
        { class: "tabla apilada" },
        h(
          "thead",
          {},
          h(
            "tr",
            {},
            ["Nombre / razón social", "Documento", "Condición IVA", "Domicilio", ""].map((t) =>
              h("th", { scope: "col" }, t),
            ),
          ),
        ),
        cuerpo,
      ),
    ),
    verMas,
  );

  async function cargar(desdeCero) {
    if (desdeCero) {
      clientes = [];
      siguiente = null;
    }
    estadoLista.textContent = "Buscando…";
    try {
      const r = await api.get(
        `/api/clientes${consulta({ buscar: buscar.input.value.trim(), cursor: desdeCero ? "" : siguiente })}`,
      );
      clientes = clientes.concat(r.clientes ?? []);
      siguiente = r.siguiente ?? null;
      estadoLista.textContent = clientes.length
        ? `${clientes.length} ${clientes.length === 1 ? "cliente" : "clientes"}.`
        : "No hay clientes con esa búsqueda.";
    } catch (error) {
      estadoLista.textContent = `No se pudieron leer los clientes: ${error.message}`;
    }
    verMas.hidden = !siguiente;
    reemplazar(
      cuerpo,
      clientes.map((c) =>
        h(
          "tr",
          {},
          h("td", { "data-label": "Nombre" }, c.nombre),
          h("td", { "data-label": "Documento" }, textoDocumento(c)),
          h("td", { "data-label": "Condición IVA" }, nombreCondicionIva(c.condicion_iva_id)),
          h("td", { "data-label": "Domicilio" }, c.domicilio || "—"),
          h(
            "td",
            { "data-acciones": "" },
            h("button", { class: "boton chico", onclick: () => abrirFormulario(c) }, "Editar"),
          ),
        ),
      ),
    );
  }

  function abrirFormulario(cliente) {
    const nombre = campo("Nombre o razón social", {
      maxlength: 200,
      value: cliente?.nombre ?? "",
      required: true,
    });
    const tipo = campo("Tipo de documento", { etiqueta: "select", opciones: TIPOS_DOC });
    tipo.input.value = String(cliente?.doc_tipo ?? 80);
    const numero = campo("Número (solo números)", {
      inputmode: "numeric",
      value: cliente?.doc_nro ?? "",
      autocomplete: "off",
    });
    const avisoNumero = h("p", { class: "aviso", role: "status" });
    const condicion = campo("Condición frente al IVA", {
      etiqueta: "select",
      opciones: CONDICIONES_IVA,
    });
    condicion.input.value = String(cliente?.condicion_iva_id ?? 5);
    const domicilio = campo("Domicilio", { maxlength: 300, value: cliente?.domicilio ?? "" });
    const email = campo("Email (opcional)", {
      type: "email",
      maxlength: 200,
      value: cliente?.email ?? "",
    });
    const error = h("p", { class: "error", role: "alert" });
    const botonArca = h(
      "button",
      { type: "button", class: "boton", onclick: buscarEnArca },
      "🔎 Buscar en ARCA",
    );
    const estadoArca = h("p", { role: "status" });

    function revisarNumero() {
      const esCuit = tipo.input.value === "80";
      avisoNumero.textContent =
        (esCuit ? avisoCuit(numero.input.value) : avisoDni(numero.input.value)) ?? "";
      botonArca.hidden = !esCuit;
    }
    numero.input.addEventListener("input", revisarNumero);
    tipo.input.addEventListener("change", revisarNumero);
    revisarNumero();

    async function buscarEnArca() {
      const cuit = soloDigitos(numero.input.value);
      if (!cuitValido(cuit)) {
        estadoArca.textContent = "Primero escribí un CUIT válido (11 números).";
        return;
      }
      botonArca.disabled = true;
      estadoArca.textContent = "Consultando el padrón de ARCA…";
      try {
        const r = await api.get(`/api/padron/${cuit}`);
        if (r.nombre) nombre.input.value = r.nombre;
        if (r.domicilio) domicilio.input.value = r.domicilio;
        if (r.condicion_iva_id) condicion.input.value = String(r.condicion_iva_id);
        estadoArca.textContent = r.condicion_iva_id
          ? "Listo: completé los datos con lo que dice ARCA. Revisalos y tocá Guardar."
          : "Completé lo que encontré. ARCA no dijo la condición frente al IVA: elegila vos.";
      } catch (e) {
        estadoArca.textContent = `No se pudo consultar ARCA (${e.message}). Cargá los datos a mano.`;
      }
      botonArca.disabled = false;
    }

    const formulario = h(
      "form",
      {
        class: "tarjeta formulario-cliente",
        novalidate: true,
        onsubmit: async (ev) => {
          ev.preventDefault();
          error.textContent = "";
          if (!nombre.input.value.trim()) {
            error.textContent = "Escribí el nombre o la razón social.";
            nombre.input.focus();
            return;
          }
          if (!soloDigitos(numero.input.value)) {
            error.textContent = "Escribí el número de documento.";
            numero.input.focus();
            return;
          }
          const datos = {
            nombre: nombre.input.value.trim(),
            doc_tipo: Number(tipo.input.value),
            doc_nro: soloDigitos(numero.input.value),
            condicion_iva_id: Number(condicion.input.value),
            domicilio: domicilio.input.value.trim() || null,
            email: email.input.value.trim() || null,
          };
          try {
            if (cliente) await api.put(`/api/clientes/${encodeURIComponent(cliente.id)}`, datos);
            else await api.post("/api/clientes", datos);
            notificar(cliente ? "Cliente actualizado." : "Cliente creado.");
            reemplazar(zonaFormulario);
            await cargar(true);
          } catch (e) {
            error.textContent = e.message;
          }
        },
      },
      h("h2", {}, cliente ? `Editar cliente: ${cliente.nombre}` : "Nuevo cliente"),
      h(
        "div",
        { class: "grilla-campos" },
        tipo.fila,
        h("div", {}, numero.fila, avisoNumero),
        h("div", { class: "fila-arca" }, botonArca, estadoArca),
      ),
      h("div", { class: "grilla-campos" }, nombre.fila, condicion.fila, domicilio.fila, email.fila),
      error,
      h(
        "div",
        { class: "acciones" },
        h(
          "button",
          { type: "button", class: "boton", onclick: () => reemplazar(zonaFormulario) },
          "Cancelar",
        ),
        h("button", { type: "submit", class: "boton primario" }, "Guardar"),
      ),
    );
    reemplazar(zonaFormulario, formulario);
    (cliente ? nombre.input : numero.input).focus();
  }

  await cargar(true);
}
