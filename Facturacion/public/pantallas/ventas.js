// Ventas sin facturar: filtros, selección, total (lo calcula la API), cliente, clase y facturar.

import { h, reemplazar, campo, idUnico } from "../lib/dom.js";
import { consulta } from "../lib/api.js";
import { pesos, fecha, fechaHora, nombreFacturaA } from "../lib/formato.js";
import { confirmar, notificar } from "../lib/dialogos.js";
import {
  CONDICIONES_IVA,
  claseParaCliente,
  motivoClaseNoPermitida,
  nombreCondicionIva,
} from "../lib/iva.js";
import { formatearCuit, textoDocumento } from "../lib/cuit.js";
import { vistaEmision, imprimirPorId, reintentar } from "../lib/emisiones.js";

const MEDIOS = {
  efectivo: "Efectivo",
  qr: "QR/Móvil",
  transferencia: "Transferencia",
  mixto: "Mixto",
};

/** Aviso de una venta con una emisión en curso (no se puede volver a facturar hasta resolverla). */
export function textoEnCurso(enCurso) {
  return enCurso?.estado === "a_confirmar"
    ? "Factura a confirmar: reintentala desde Historial."
    : "Tiene una factura en curso: esperá o revisala en Historial.";
}

/**
 * La empresa de las ventas elegidas (transferencias de empresa, migración 72):
 * - { estado: "ninguna" }: ninguna venta elegida es de una empresa;
 * - { estado: "una", empresa }: todas son de la misma empresa;
 * - { estado: "varias" }: hay ventas de distintas empresas o mezcladas con ventas sin empresa.
 */
export function empresaDeSeleccion(ventas) {
  const lista = [...ventas];
  const conEmpresa = lista.filter((v) => v.empresa);
  if (conEmpresa.length === 0) return { estado: "ninguna" };
  const ids = new Set(conEmpresa.map((v) => v.empresa.id));
  if (ids.size === 1 && conEmpresa.length === lista.length)
    return { estado: "una", empresa: conEmpresa[0].empresa };
  return { estado: "varias" };
}

/**
 * Ventas elegidas que son de una empresa con otro CUIT que el cliente: no se facturan a ese cliente.
 * Devuelve el texto del problema o null.
 */
export function ventaDeOtraEmpresa(ventas, cliente) {
  if (!cliente) return null;
  const doc = String(cliente.doc_nro ?? "");
  const otra = [...ventas].find(
    (v) => v.empresa && (cliente.doc_tipo !== 80 || v.empresa.cuit !== doc),
  );
  if (!otra) return null;
  return `La venta N° ${otra.id} es de ${otra.empresa.razon_social} (CUIT ${formatearCuit(otra.empresa.cuit)}), no de ${cliente.nombre}: facturá cada empresa por separado.`;
}

/** Texto de la factura A del administrador donde ya está una venta (migración 73), o null. */
export function textoFacturaA(facturaA) {
  if (!facturaA) return null;
  return `En la ${nombreFacturaA(facturaA.numero, facturaA.id)} del administrador${
    facturaA.depositada ? " (depositada)" : ""
  }: se facturan juntas.`;
}

/** Qué ventas quedaron facturadas y cuáles no, según las emisiones que devolvió la API. */
export function resumirFacturacion(emisiones, elegidas) {
  const facturadas = new Set();
  for (const e of emisiones) {
    if (e.estado === "autorizada") for (const id of e.venta_ids ?? []) facturadas.add(Number(id));
  }
  return {
    aprobadas: emisiones.filter((e) => e.estado === "autorizada").length,
    facturadas: elegidas.map(Number).filter((id) => facturadas.has(id)),
    sinFacturar: elegidas.map(Number).filter((id) => !facturadas.has(id)),
  };
}

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  // Ventas de una sola empresa: se llega desde Empresas → "Facturar sus ventas" (#/ventas?empresa=N,
  // migración 73). Se eligen todas y se propone una sola factura.
  const empresaFiltro = Number(ctx.parametro?.("empresa")) || null;
  let elegirTodasAlCargar = Boolean(empresaFiltro);
  const seleccion = new Map(); // id → venta
  let ventas = [];
  let siguiente = null;
  let cliente = null;
  let pedidoTotal = 0;
  let temporizadorTotal = null;

  // --- Filtros -------------------------------------------------------------------------------
  const vendedor = campo("Vendedor", {
    etiqueta: "select",
    opciones: [["", "Todos los vendedores"]],
  });
  const desde = campo("Desde", { type: "date" });
  const hasta = campo("Hasta", { type: "date" });
  const filtros = h(
    "form",
    {
      class: "filtros tarjeta",
      onsubmit: (ev) => {
        ev.preventDefault();
        cargar(true);
      },
    },
    vendedor.fila,
    desde.fila,
    hasta.fila,
    h("button", { type: "submit", class: "boton primario" }, "Buscar"),
  );

  // --- Lista ---------------------------------------------------------------------------------
  const estadoLista = h("p", { class: "estado-lista", role: "status" });
  const cuerpoTabla = h("tbody");
  const todas = h("input", {
    type: "checkbox",
    "aria-label": "Elegir todas las ventas de la lista",
  });
  todas.addEventListener("change", () => {
    for (const v of ventas) {
      if (todas.checked && !v.emision_en_curso) seleccion.set(v.id, v);
      else seleccion.delete(v.id);
    }
    pintarFilas();
    cambioSeleccion();
  });
  const tabla = h(
    "table",
    { class: "tabla apilada" },
    h(
      "thead",
      {},
      h(
        "tr",
        {},
        h("th", { scope: "col" }, todas),
        ["Fecha", "Vendedor", "Caja", "Servicio", "Patente", "Medio", "Precio"].map((t) =>
          h("th", { scope: "col" }, t),
        ),
      ),
    ),
    cuerpoTabla,
  );
  const verMas = h(
    "button",
    { class: "boton", hidden: true, onclick: () => cargar(false) },
    "Ver más",
  );

  // --- Total seleccionado (lo calcula la API) -----------------------------------------------
  const total = h(
    "div",
    { class: "total-seleccion", "aria-live": "polite" },
    "Elegí una o más ventas de la lista.",
  );

  // --- Cliente -------------------------------------------------------------------------------
  const nombreGrupoCliente = idUnico("cliente");
  const radioCF = h("input", {
    type: "radio",
    name: nombreGrupoCliente,
    value: "cf",
    checked: true,
  });
  const radioCliente = h("input", { type: "radio", name: nombreGrupoCliente, value: "cliente" });
  const buscador = campo("Buscar cliente (nombre, CUIT o DNI)", {
    type: "search",
    autocomplete: "off",
  });
  const resultadosClientes = h("ul", {
    class: "lista-clientes",
    "aria-label": "Clientes encontrados",
  });
  const clienteElegido = h("p", { class: "cliente-elegido", "aria-live": "polite" });
  const zonaBuscador = h(
    "div",
    { class: "buscador-cliente", hidden: true },
    buscador.fila,
    resultadosClientes,
    clienteElegido,
    h("p", {}, "¿No está? ", h("a", { href: "#/clientes" }, "Crear un cliente nuevo"), "."),
  );
  let temporizadorBusqueda = null;
  buscador.input.addEventListener("input", () => {
    clearTimeout(temporizadorBusqueda);
    temporizadorBusqueda = setTimeout(buscarClientes, 300);
  });
  for (const r of [radioCF, radioCliente]) {
    r.addEventListener("change", () => {
      clienteDeEmpresa = false;
      zonaBuscador.hidden = !radioCliente.checked;
      if (radioCF.checked) elegirCliente(null);
      else buscador.input.focus();
      actualizarClase();
    });
  }

  // --- Empresa de las ventas elegidas (migración 72) -----------------------------------------
  // Si todas las ventas elegidas son transferencias de una misma empresa, se factura a esa empresa:
  // su cliente de facturación (mismo CUIT) queda elegido o se carga con su razón social y su CUIT.
  const zonaEmpresa = h("div", { class: "empresa-venta", hidden: true, "aria-live": "polite" });
  let empresaActual = null; // id de la empresa ya propuesta para la selección actual
  let clienteDeEmpresa = false; // el cliente lo puso la empresa (se saca si la selección cambia)

  // --- Clase y agrupación --------------------------------------------------------------------
  const nombreGrupoClase = idUnico("clase");
  const radioA = h("input", { type: "radio", name: nombreGrupoClase, value: "A" });
  const radioB = h("input", { type: "radio", name: nombreGrupoClase, value: "B", checked: true });
  const motivoClase = h("p", { class: "aviso-clase", role: "status" });
  for (const r of [radioA, radioB]) r.addEventListener("change", actualizarClase);

  const nombreGrupoModo = idUnico("modo");
  const radioSeparadas = h("input", {
    type: "radio",
    name: nombreGrupoModo,
    value: "separadas",
    checked: true,
  });
  const radioAgrupar = h("input", { type: "radio", name: nombreGrupoModo, value: "agrupar" });

  const botonFacturar = h(
    "button",
    { class: "boton primario grande", disabled: true, onclick: facturar },
    "Facturar",
  );
  const resultados = h("section", {
    class: "resultados",
    "aria-live": "polite",
    "aria-label": "Resultado de la facturación",
  });

  const panel = h(
    "section",
    { class: "tarjeta panel-facturar", "aria-label": "Facturar las ventas elegidas" },
    h("h2", {}, "Facturar"),
    total,
    h(
      "fieldset",
      {},
      h("legend", {}, "¿A quién?"),
      zonaEmpresa,
      h("label", { class: "opcion" }, radioCF, " Consumidor final (sin identificar)"),
      h("label", { class: "opcion" }, radioCliente, " Un cliente (con CUIT o DNI)"),
      zonaBuscador,
    ),
    h(
      "fieldset",
      {},
      h("legend", {}, "Tipo de factura"),
      h("label", { class: "opcion" }, radioB, " Factura B"),
      h("label", { class: "opcion" }, radioA, " Factura A"),
      motivoClase,
    ),
    h(
      "fieldset",
      {},
      h("legend", {}, "Si elegiste varias ventas"),
      h("label", { class: "opcion" }, radioSeparadas, " Una factura por cada venta"),
      h("label", { class: "opcion" }, radioAgrupar, " Una sola factura con todas"),
    ),
    botonFacturar,
    resultados,
  );

  const filtroEmpresa = h("p", { class: "filtro-empresa", role: "status" });
  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    empresaFiltro
      ? filtroEmpresa
      : h(
          "p",
          { class: "intro" },
          "Acá están las ventas que todavía no tienen factura, de todos los vendedores. Elegí las que querés facturar.",
        ),
    filtros,
    h(
      "div",
      { class: "dos-columnas llena" },
      h(
        "section",
        { class: "lista columna-lista", "aria-label": "Ventas sin facturar" },
        estadoLista,
        h("div", { class: "contenedor-tabla llena" }, tabla),
        verMas,
      ),
      panel,
    ),
  );

  // --- Lógica --------------------------------------------------------------------------------
  try {
    const vendedores = await api.get("/api/vendedores");
    for (const v of vendedores ?? []) vendedor.input.append(h("option", { value: v.id }, v.nombre));
  } catch (error) {
    notificar(`No se pudo leer la lista de vendedores: ${error.message}`, "error");
  }

  async function cargar(desdeCero) {
    if (desdeCero) {
      ventas = [];
      siguiente = null;
    }
    estadoLista.textContent = "Buscando ventas…";
    verMas.disabled = true;
    try {
      const r = await api.get(
        `/api/ventas${consulta({
          estado: "sin_facturar",
          vendedor: vendedor.input.value,
          desde: desde.input.value,
          hasta: hasta.input.value,
          empresa: empresaFiltro ?? "",
          cursor: desdeCero ? "" : siguiente,
        })}`,
      );
      ventas = ventas.concat(r.ventas ?? []);
      siguiente = r.siguiente ?? null;
      estadoLista.textContent = ventas.length
        ? `${ventas.length} ${ventas.length === 1 ? "venta" : "ventas"} sin facturar${siguiente ? ' (hay más: tocá "Ver más")' : ""}.`
        : "No hay ventas sin facturar con esos filtros. 🎉";
    } catch (error) {
      estadoLista.textContent = `No se pudieron leer las ventas: ${error.message}`;
    }
    verMas.hidden = !siguiente;
    verMas.disabled = false;
    if (empresaFiltro) pintarFiltroEmpresa();
    if (elegirTodasAlCargar) {
      elegirTodasAlCargar = false;
      for (const v of ventas) if (!v.emision_en_curso) seleccion.set(v.id, v);
      pintarFilas();
      cambioSeleccion();
      if (seleccion.size > 1) radioAgrupar.checked = true;
      return;
    }
    pintarFilas();
  }

  function pintarFiltroEmpresa() {
    const empresa = ventas.find((v) => v.empresa)?.empresa;
    reemplazar(
      filtroEmpresa,
      empresa
        ? [
            "🏢 Ventas de ",
            h("strong", {}, empresa.razon_social),
            ` (CUIT ${formatearCuit(empresa.cuit)}). Al facturarlas, la factura queda en "Facturas A" del Sistema VTV para que el administrador marque el depósito. `,
          ]
        : "🏢 Ventas de la empresa elegida en Empresas. ",
      h("a", { href: "#/ventas" }, "Ver todas las ventas"),
    );
  }

  function pintarFilas() {
    reemplazar(
      cuerpoTabla,
      ventas.map((v) => {
        const enCurso = v.emision_en_curso;
        if (enCurso) seleccion.delete(v.id);
        const marcada = seleccion.has(v.id);
        const check = h("input", {
          type: "checkbox",
          checked: marcada,
          disabled: Boolean(enCurso),
          "aria-label": enCurso
            ? `La venta ${v.id} tiene una factura en curso: no se puede elegir`
            : `Elegir la venta ${v.id} de ${v.patente ?? "sin patente"} por ${pesos(v.precio)}`,
        });
        check.addEventListener("change", () => {
          if (check.checked) seleccion.set(v.id, v);
          else seleccion.delete(v.id);
          fila.classList.toggle("elegida", check.checked);
          cambioSeleccion();
        });
        const fila = h(
          "tr",
          { class: marcada ? "elegida" : enCurso ? "en-curso" : "", "data-venta": v.id },
          h(
            "td",
            { "data-acciones": "" },
            check,
            enCurso ? h("span", { class: "aviso-en-curso" }, textoEnCurso(enCurso)) : null,
          ),
          h("td", { "data-label": "Fecha" }, v.creado_en ? fechaHora(v.creado_en) : fecha(v.fecha)),
          h("td", { "data-label": "Vendedor" }, v.vendedor_nombre ?? "—"),
          h("td", { "data-label": "Caja" }, v.caja_nombre ?? "—"),
          h("td", { "data-label": "Servicio" }, v.servicio_nombre ?? "—"),
          h("td", { "data-label": "Patente" }, v.patente ?? "—"),
          h(
            "td",
            { "data-label": "Medio" },
            MEDIOS[v.medio] ?? v.medio ?? "—",
            v.empresa
              ? h(
                  "span",
                  { class: "empresa-de-venta", title: `CUIT ${formatearCuit(v.empresa.cuit)}` },
                  v.empresa.razon_social,
                )
              : null,
            v.factura_a
              ? h("span", { class: "factura-a-de-venta" }, textoFacturaA(v.factura_a))
              : null,
          ),
          h("td", { "data-label": "Precio", class: "numero" }, pesos(v.precio)),
        );
        return fila;
      }),
    );
    const elegibles = ventas.filter((v) => !v.emision_en_curso);
    todas.checked = elegibles.length > 0 && elegibles.every((v) => seleccion.has(v.id));
  }

  function actualizarEmpresa() {
    const r = empresaDeSeleccion(seleccion.values());
    if (r.estado === "una") {
      if (empresaActual === r.empresa.id) return;
      empresaActual = r.empresa.id;
      proponerEmpresa(r.empresa);
      return;
    }
    empresaActual = null;
    if (clienteDeEmpresa) {
      clienteDeEmpresa = false;
      radioCF.checked = true;
      zonaBuscador.hidden = true;
      elegirCliente(null);
    }
    if (r.estado === "varias") {
      reemplazar(
        zonaEmpresa,
        h(
          "p",
          { class: "aviso" },
          "Elegiste ventas de distintas empresas (o mezcladas con ventas sin empresa). Cada factura va a un solo cliente: elegí las ventas de una empresa por vez.",
        ),
      );
      zonaEmpresa.hidden = false;
    } else {
      reemplazar(zonaEmpresa);
      zonaEmpresa.hidden = true;
    }
  }

  async function proponerEmpresa(empresa) {
    const titulo = h(
      "p",
      { class: "empresa-titulo" },
      "🏢 Empresa de la venta: ",
      h("strong", {}, empresa.razon_social),
      ` · CUIT ${formatearCuit(empresa.cuit)}`,
    );
    zonaEmpresa.hidden = false;
    radioCliente.checked = true;
    zonaBuscador.hidden = false;
    clienteDeEmpresa = true;
    if (!empresa.cliente_id) {
      elegirCliente(null);
      reemplazar(zonaEmpresa, titulo, formularioEmpresa(empresa, titulo));
      return;
    }
    reemplazar(
      zonaEmpresa,
      titulo,
      h("p", { class: "ayuda", role: "status" }, "Buscando el cliente…"),
    );
    try {
      const r = await api.get(`/api/clientes${consulta({ buscar: empresa.cuit })}`);
      if (empresaActual !== empresa.id) return; // cambió la selección mientras tanto
      const c = (r.clientes ?? []).find((x) => x.id === empresa.cliente_id);
      if (!c) throw new Error("no encontré el cliente con ese CUIT");
      clienteDeEmpresa = true;
      elegirCliente(c);
      reemplazar(zonaEmpresa, titulo);
    } catch (error) {
      if (empresaActual !== empresa.id) return;
      reemplazar(
        zonaEmpresa,
        titulo,
        h(
          "p",
          { class: "error", role: "alert" },
          `No se pudo traer el cliente de la empresa (${error.message}): buscalo abajo.`,
        ),
      );
    }
  }

  /** Alta del cliente de facturación con la razón social y el CUIT de la empresa. */
  function formularioEmpresa(empresa, titulo) {
    const condicion = campo("Condición frente al IVA", {
      etiqueta: "select",
      opciones: [["", "Elegí la condición…"], ...CONDICIONES_IVA],
    });
    const domicilio = campo("Domicilio (opcional)", { maxlength: 300, autocomplete: "off" });
    const estado = h("p", { class: "ayuda", role: "status" }, "Consultando sus datos en ARCA…");
    const error = h("p", { class: "error", role: "alert" });
    const guardar = h(
      "button",
      { type: "button", class: "boton primario", onclick: guardarCliente },
      "Guardar como cliente",
    );

    // La condición frente al IVA no está en la empresa: se trae del padrón (si se puede).
    (async () => {
      try {
        const r = await api.get(`/api/padron/${encodeURIComponent(empresa.cuit)}`);
        if (r.domicilio && !domicilio.input.value) domicilio.input.value = r.domicilio;
        if (r.condicion_iva_id && !condicion.input.value)
          condicion.input.value = String(r.condicion_iva_id);
        estado.textContent = r.condicion_iva_id
          ? "Completé la condición y el domicilio con lo que dice ARCA: revisalos y guardá."
          : "ARCA no dijo la condición frente al IVA: elegila vos.";
      } catch (e) {
        estado.textContent = `No se pudo consultar ARCA (${e.message}): elegí la condición a mano.`;
      }
    })();

    async function guardarCliente() {
      error.textContent = "";
      if (!condicion.input.value) {
        error.textContent = "Elegí la condición frente al IVA de la empresa.";
        condicion.input.focus();
        return;
      }
      guardar.disabled = true;
      try {
        const c = await api.post("/api/clientes", {
          nombre: empresa.razon_social,
          doc_tipo: 80,
          doc_nro: empresa.cuit,
          condicion_iva_id: Number(condicion.input.value),
          domicilio: domicilio.input.value.trim() || null,
        });
        // Las demás ventas de la empresa ya tienen cliente: no se vuelve a pedir.
        for (const v of [...ventas, ...seleccion.values()])
          if (v.empresa?.id === empresa.id) v.empresa.cliente_id = c.id;
        notificar(`${empresa.razon_social} quedó cargada como cliente.`);
        if (empresaActual !== empresa.id) return;
        clienteDeEmpresa = true;
        elegirCliente(c);
        reemplazar(zonaEmpresa, titulo);
      } catch (e) {
        error.textContent = e.message;
        guardar.disabled = false;
      }
    }

    return h(
      "div",
      { class: "empresa-nueva" },
      h(
        "p",
        {},
        "Todavía no es cliente de facturación: se carga con esta razón social y este CUIT.",
      ),
      condicion.fila,
      domicilio.fila,
      estado,
      error,
      guardar,
    );
  }

  function cambioSeleccion() {
    actualizarEmpresa();
    const n = seleccion.size;
    botonFacturar.disabled = n === 0;
    botonFacturar.textContent =
      n === 0 ? "Facturar" : `Facturar ${n} ${n === 1 ? "venta" : "ventas"}`;
    radioAgrupar.disabled = n < 2;
    if (n < 2) radioSeparadas.checked = true;
    clearTimeout(temporizadorTotal);
    if (n === 0) {
      total.textContent = "Elegí una o más ventas de la lista.";
      return;
    }
    total.textContent = "Calculando el total…";
    temporizadorTotal = setTimeout(pedirTotal, 250);
  }

  async function pedirTotal() {
    const numero = ++pedidoTotal;
    try {
      const r = await api.post("/api/ventas/total", { venta_ids: [...seleccion.keys()] });
      if (numero !== pedidoTotal) return; // llegó una respuesta vieja
      const noFacturables = Array.isArray(r.no_facturables) ? r.no_facturables : [];
      reemplazar(
        total,
        h(
          "span",
          { class: "total-grande" },
          `${r.cantidad} ${r.cantidad === 1 ? "venta" : "ventas"} · Total ${pesos(r.total)}`,
        ),
        h("span", { class: "total-detalle" }, `Neto ${pesos(r.neto)} + IVA 21 % ${pesos(r.iva)}`),
        noFacturables.length
          ? h(
              "span",
              { class: "aviso no-facturables", role: "alert" },
              `${noFacturables.length === 1 ? "La venta" : "Las ventas"} N° ${noFacturables.join(", ")} ya no ${
                noFacturables.length === 1 ? "se puede" : "se pueden"
              } facturar (ya se facturó, se anuló o cambió) y no ${noFacturables.length === 1 ? "suma" : "suman"} al total. `,
              h(
                "button",
                {
                  type: "button",
                  class: "boton chico",
                  onclick: () => {
                    for (const id of noFacturables) seleccion.delete(id);
                    pintarFilas();
                    cambioSeleccion();
                  },
                },
                "Sacarlas de la selección",
              ),
            )
          : null,
      );
    } catch (error) {
      if (numero === pedidoTotal)
        total.textContent = `No se pudo calcular el total: ${error.message}`;
    }
  }

  async function buscarClientes() {
    const texto = buscador.input.value.trim();
    if (texto.length < 2) {
      reemplazar(resultadosClientes);
      return;
    }
    try {
      const r = await api.get(`/api/clientes${consulta({ buscar: texto })}`);
      const lista = r.clientes ?? [];
      reemplazar(
        resultadosClientes,
        lista.length
          ? lista.map((c) =>
              h(
                "li",
                {},
                h(
                  "button",
                  {
                    type: "button",
                    class: "boton opcion-cliente",
                    onclick: () => {
                      clienteDeEmpresa = false;
                      elegirCliente(c);
                    },
                  },
                  `${c.nombre} · ${textoDocumento(c)} · ${nombreCondicionIva(c.condicion_iva_id)}`,
                ),
              ),
            )
          : h("li", {}, "No encontré clientes con ese nombre o documento."),
      );
    } catch (error) {
      reemplazar(
        resultadosClientes,
        h("li", { class: "error" }, `No se pudo buscar: ${error.message}`),
      );
    }
  }

  function elegirCliente(c) {
    cliente = c;
    if (c) {
      clienteElegido.textContent = `Cliente elegido: ${c.nombre} (${textoDocumento(c)}, ${nombreCondicionIva(c.condicion_iva_id)}).`;
      reemplazar(resultadosClientes);
    } else {
      clienteElegido.textContent = "";
    }
    // Se propone la clase que le corresponde.
    const clase = claseParaCliente(cliente);
    radioA.checked = clase === "A";
    radioB.checked = clase === "B";
    actualizarClase();
  }

  function claseElegida() {
    return radioA.checked ? "A" : "B";
  }

  function actualizarClase() {
    const usandoCliente = radioCliente.checked;
    const motivo =
      usandoCliente && !cliente
        ? null
        : motivoClaseNoPermitida(usandoCliente ? cliente : null, claseElegida());
    motivoClase.textContent = motivo ?? "";
    motivoClase.classList.toggle("error", Boolean(motivo));
  }

  async function facturar() {
    if (seleccion.size === 0) return;
    if (radioCliente.checked && !cliente) {
      notificar('Elegí el cliente (o marcá "Consumidor final").', "error");
      buscador.input.focus();
      return;
    }
    const clase = claseElegida();
    const motivo = motivoClaseNoPermitida(radioCliente.checked ? cliente : null, clase);
    if (motivo) {
      notificar(motivo, "error");
      return;
    }
    // Una venta de una empresa nunca se factura a otro cliente (otro CUIT).
    const otraEmpresa = radioCliente.checked
      ? ventaDeOtraEmpresa(seleccion.values(), cliente)
      : null;
    if (otraEmpresa) {
      notificar(otraEmpresa, "error");
      return;
    }
    const agrupar = radioAgrupar.checked && seleccion.size > 1;
    const deEmpresa = empresaDeSeleccion(seleccion.values()).estado === "una";
    const produccion = ctx.estado()?.ambiente === "produccion";
    const quien =
      cliente && radioCliente.checked
        ? `${cliente.nombre} (${textoDocumento(cliente)})`
        : "Consumidor final";
    const cuantas =
      seleccion.size === 1
        ? "1 factura"
        : agrupar
          ? "1 factura con todas las ventas"
          : `${seleccion.size} facturas (una por venta)`;
    const ok = await confirmar(
      [
        `Vas a emitir ${cuantas} ${clase} a ${quien}.`,
        total.textContent,
        produccion
          ? "Estás en PRODUCCIÓN: las facturas tienen validez fiscal."
          : "Estás en HOMOLOGACIÓN: son facturas de prueba, sin validez fiscal.",
      ],
      { titulo: "Confirmá la factura", si: "Sí, facturar" },
    );
    if (!ok) return;

    botonFacturar.disabled = true;
    botonFacturar.textContent = "Facturando… (puede tardar unos segundos)";
    reemplazar(resultados, h("p", { role: "status" }, "Enviando a ARCA…"));
    try {
      const r = await api.post("/api/facturas", {
        venta_ids: [...seleccion.keys()],
        cliente_id: radioCliente.checked && cliente ? cliente.id : null,
        clase,
        agrupar,
      });
      mostrarResultados(r.emisiones ?? [], r.error ?? null, [...seleccion.keys()], deEmpresa);
      for (const em of r.emisiones ?? []) {
        if (em.estado === "autorizada") await imprimirPorId(ctx, em.id);
      }
      seleccion.clear();
    } catch (error) {
      reemplazar(
        resultados,
        h("p", { class: "error", role: "alert" }, `No se pudo facturar: ${error.message}`),
      );
    }
    cambioSeleccion();
    await cargar(true);
  }

  function mostrarResultados(emisiones, error, elegidas, deEmpresa = false) {
    const r = resumirFacturacion(emisiones, elegidas);
    const enFacturasA =
      deEmpresa && r.aprobadas > 0
        ? h(
            "p",
            { class: "aviso aviso-factura-a" },
            r.aprobadas === 1
              ? '📄 La factura quedó guardada en "Facturas A" del Sistema VTV: el administrador marca el depósito cuando la empresa pague.'
              : '📄 Las facturas quedaron guardadas en "Facturas A" del Sistema VTV: el administrador marca el depósito cuando la empresa pague.',
          )
        : null;
    reemplazar(
      resultados,
      h(
        "h2",
        {},
        `Resultado: ${r.aprobadas} de ${emisiones.length} ${emisiones.length === 1 ? "factura aprobada" : "facturas aprobadas"}`,
      ),
      error ? h("p", { class: "error", role: "alert" }, error) : null,
      enFacturasA,
      r.facturadas.length || r.sinFacturar.length
        ? h(
            "ul",
            { class: "resumen-facturacion" },
            r.facturadas.length
              ? h("li", {}, `✅ Facturadas: ${r.facturadas.map((id) => `N° ${id}`).join(", ")}`)
              : null,
            r.sinFacturar.length
              ? h("li", {}, `☐ Sin facturar: ${r.sinFacturar.map((id) => `N° ${id}`).join(", ")}`)
              : null,
          )
        : null,
      emisiones.map((em) => tarjeta(em)),
    );
  }

  function tarjeta(em) {
    const el = vistaEmision(em, {
      alImprimir: (e) => imprimirPorId(ctx, e.id),
      alReintentar: async (e) => {
        try {
          const nueva = await reintentar(ctx, e);
          el.replaceWith(tarjeta(nueva));
          if (nueva.estado === "autorizada") await imprimirPorId(ctx, nueva.id);
          await cargar(true);
        } catch (error) {
          notificar(`No se pudo reintentar: ${error.message}`, "error");
        }
      },
    });
    return el;
  }

  await cargar(true);
  cambioSeleccion();
}
