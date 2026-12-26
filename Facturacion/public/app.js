// Arranque de la app: login, barra con el modo (homologación / producción), menú, pantallas y
// asistente de configuración (tutorial).

import { crearApi } from "./lib/api.js";
import { rutaInicial } from "./lib/conexion.js";
import { crearColectorLog } from "./lib/log-vivo.js";
import { h, reemplazar } from "./lib/dom.js";
import { instalarTeclado } from "./lib/teclado.js";
import { notificar } from "./lib/dialogos.js";
import { crearAsistente } from "./tutorial/asistente.js";
import { existeCaptura } from "./tutorial/capturas.js";
import * as login from "./pantallas/login.js";
import * as ventas from "./pantallas/ventas.js";
import * as clientes from "./pantallas/clientes.js";
import * as empresas from "./pantallas/empresas.js";
import * as historial from "./pantallas/historial.js";
import * as notas from "./pantallas/notas-credito.js";
import * as configuracion from "./pantallas/configuracion.js";
import * as conectar from "./pantallas/conectar.js";
import * as log from "./pantallas/log.js";
import * as verificar from "./pantallas/verificar.js";

/** Pantallas del menú: ruta → módulo, título y sección del tutorial que abre su "?". */
export const PANTALLAS = {
  ventas: { modulo: ventas, titulo: "Ventas", ayuda: "uso-facturar" },
  empresas: { modulo: empresas, titulo: "Empresas", ayuda: "uso-facturar" },
  clientes: { modulo: clientes, titulo: "Clientes", ayuda: "uso-cliente" },
  historial: { modulo: historial, titulo: "Historial", ayuda: "uso-reimprimir" },
  notas: { modulo: notas, titulo: "Notas de crédito", ayuda: "uso-nota-credito" },
  conectar: { modulo: conectar, titulo: "Conectar con ARCA", ayuda: "arca-ingresar" },
  configuracion: { modulo: configuracion, titulo: "Configuración", ayuda: "app-emisor" },
  verificar: { modulo: verificar, titulo: "Verificar", ayuda: "test-verificar" },
  log: { modulo: log, titulo: "Log", ayuda: "test-errores", soloAdmin: true },
};

const raiz = document.getElementById("app");
const raizTutorial = document.getElementById("tutorial-raiz");

let estado = null;
let configCache = null;
let asistente = null;
// Log en vivo (solo admin): junta en memoria desde que se abre la app; al salir se borra.
let colectorLog = null;
let esAdmin = false;

const api = crearApi({
  alExpirar: () => mostrarLogin("Tu sesión venció. Ingresá de nuevo."),
});

const ctx = {
  api,
  estado: () => estado,
  async configuracion() {
    if (!configCache) configCache = await api.get("/api/configuracion");
    return configCache;
  },
  invalidarConfiguracion() {
    configCache = null;
  },
  async recargarEstado() {
    estado = await api.get("/api/estado");
    pintarModo();
    return estado;
  },
  irA(ruta) {
    location.hash = `#/${ruta}`;
  },
  /** Un parámetro de la ruta actual (#/ventas?empresa=3 → parametro("empresa") = "3"). */
  parametro(nombre) {
    return new URLSearchParams(location.hash.split("?")[1] ?? "").get(nombre);
  },
  ayuda(seccion) {
    asistente?.abrir({ seccion });
  },
  get log() {
    return colectorLog;
  },
};

function mostrarLogin(mensaje) {
  asistente?.cerrar();
  document.body.classList.remove("app-completa");
  colectorLog?.detener();
  colectorLog = null;
  esAdmin = false;
  estado = null;
  configCache = null;
  login.montar(raiz, {
    api,
    mensaje,
    alEntrar: () => arrancar(),
  });
}

function indicadorModo() {
  const produccion = estado?.ambiente === "produccion";
  return h(
    "span",
    {
      id: "indicador-modo",
      class: `modo ${produccion ? "produccion" : "homologacion"}`,
      title: produccion
        ? "Las facturas tienen validez fiscal"
        : "Pruebas: las facturas no tienen validez fiscal",
    },
    produccion ? "✅ PRODUCCIÓN" : "🧪 HOMOLOGACIÓN (pruebas)",
  );
}

function pintarModo() {
  const actual = document.getElementById("indicador-modo");
  if (actual) actual.replaceWith(indicadorModo());
}

function armarShell() {
  const usuario = api.usuario();
  // La app ocupa justo la ventana: sin scroll de página; cada pantalla se desplaza por dentro.
  document.body.classList.add("app-completa");
  const enlaces = Object.entries(PANTALLAS)
    .filter(([, p]) => !p.soloAdmin || esAdmin)
    .map(([ruta, p], i) =>
      h(
        "a",
        {
          href: `#/${ruta}`,
          "data-ruta": ruta,
          // Alt+1…9 va directo a cada pantalla (lib/teclado.js).
          ...(i < 9 ? { "aria-keyshortcuts": `Alt+${i + 1}`, title: `Alt+${i + 1}` } : {}),
        },
        p.titulo,
      ),
    );
  reemplazar(
    raiz,
    h(
      "header",
      { class: "barra" },
      h(
        "div",
        { class: "barra-arriba" },
        h("strong", { class: "marca" }, "Facturación VTV"),
        indicadorModo(),
        h(
          "div",
          { class: "barra-usuario" },
          h("span", {}, usuario?.nombre ?? usuario?.email ?? ""),
          h(
            "button",
            {
              class: "boton chico",
              onclick: () => {
                api.salir();
                mostrarLogin("Saliste. ¡Hasta luego!");
              },
            },
            "Salir",
          ),
        ),
      ),
      h(
        "nav",
        { class: "menu", "aria-label": "Menú principal", "data-menu": "", "data-flechas": "" },
        enlaces,
        h(
          "button",
          { class: "boton boton-tutorial", onclick: () => asistente.abrirIndice() },
          "📘 Tutorial",
        ),
      ),
    ),
    h("main", { id: "contenido", tabindex: "-1" }),
  );
}

async function mostrarPantalla() {
  const ruta = (location.hash.replace(/^#\/?/, "").split("?")[0] || "ventas").trim();
  const pantalla = PANTALLAS[ruta] ?? PANTALLAS.ventas;
  const contenido = document.getElementById("contenido");
  if (!contenido) return;
  for (const a of document.querySelectorAll(".menu a")) {
    if (a.dataset.ruta === ruta) a.setAttribute("aria-current", "page");
    else a.removeAttribute("aria-current");
  }
  const encabezado = h(
    "div",
    { class: "encabezado-pantalla" },
    h("h1", {}, pantalla.titulo),
    h(
      "button",
      {
        class: "boton ayuda",
        "aria-label": `Ayuda de ${pantalla.titulo}: abre el tutorial de esta pantalla`,
        title: "Ayuda",
        onclick: () => ctx.ayuda(pantalla.ayuda),
      },
      "?",
    ),
  );
  const cuerpo = h("div", { class: "cuerpo-pantalla" });
  reemplazar(contenido, encabezado, cuerpo);
  document.title = `${pantalla.titulo} · Facturación ARCA`;
  try {
    await pantalla.modulo.montar(cuerpo, ctx);
  } catch (error) {
    reemplazar(
      cuerpo,
      h("p", { class: "error", role: "alert" }, `No se pudo cargar la pantalla: ${error.message}`),
    );
  }
}

async function arrancar() {
  try {
    const { usuario } = await api.get("/api/sesion");
    esAdmin = usuario?.rol === "admin";
    estado = await api.get("/api/estado");
  } catch (error) {
    if (error.status === 401 || error.status === 403) {
      api.salir();
      mostrarLogin(error.status === 403 ? error.message : undefined);
    } else {
      reemplazar(raiz, h("p", { class: "error", role: "alert" }, error.message));
    }
    return;
  }
  if (esAdmin && !colectorLog) {
    colectorLog = crearColectorLog({ api });
    colectorLog.iniciar();
  }
  armarShell();
  // Sin conexión con ARCA (certificado, emisor o punto de venta): se arranca en el asistente corto
  // "Conectar con ARCA"; el tutorial largo queda en el botón 📘 y en "Ver los pasos con imágenes".
  const sinConectar = rutaInicial(estado);
  if (sinConectar && !location.hash.replace(/^#\/?/, "")) location.hash = `#/${sinConectar}`;
  asistente = crearAsistente({
    raiz: raizTutorial,
    api,
    existeCaptura,
    obtenerDatos: async () => {
      const datos = {};
      try {
        const c = await ctx.configuracion();
        Object.assign(datos, {
          cuit: c.cuit,
          razon_social: c.razon_social,
          punto_venta: c.punto_venta,
        });
      } catch {
        // Sin configuración todavía: se usan los datos que cargó en el tutorial.
      }
      try {
        const certs = await api.get("/api/certificados");
        datos.alias = certs?.homologacion?.alias || undefined;
        datos.alias_produccion = certs?.produccion?.alias || undefined;
      } catch {
        // idem
      }
      return datos;
    },
    alNavegar: (ruta) => ctx.irA(ruta),
  });
  await mostrarPantalla();
  if (sinConectar) return;
  try {
    await asistente.abrirSiCorresponde(estado);
  } catch (error) {
    notificar(`No se pudo abrir el tutorial: ${error.message}`, "error");
  }
}

window.addEventListener("hashchange", () => {
  if (api.sesion()) mostrarPantalla();
});

instalarTeclado();
if (api.sesion()) arrancar();
else mostrarLogin();
