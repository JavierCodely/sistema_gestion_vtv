// "Verificar todo" (lado servidor): certificado y clave, vencimiento, servidores de ARCA, WSAA, punto de
// venta + último comprobante, y Supabase. La impresora la verifica el navegador. No escribe nada.
import { listaErrores } from "./cliente.js";
import {
  correspondenEntreSi,
  datosCertificado,
  leerCertificado,
  leerClave,
  leerCredenciales,
} from "./certificados.js";
import { explicarExcepcion } from "./errores.js";

const AVISO_VENCIMIENTO_DIAS = 30;

function chequeo(id, titulo, ok, detalle, solucion = "") {
  return { id, titulo, ok, detalle, solucion: ok ? "" : solucion };
}

/**
 * @param {object} deps
 * @param {object} deps.config configuración de la BD (_facturacion_config)
 * @param {string} deps.dirCerts
 * @param {(o: {ambiente, cuit, cert, key}) => import("./cliente.js").InterfazArca} deps.crearArca
 * @param {(nombre: string, args?: object) => Promise<any>} deps.rpc
 */
export async function verificarTodo({ config, dirCerts, crearArca, rpc, ahora = new Date() }) {
  const chequeos = [];
  const ambiente = config.ambiente;
  const nombreAmbiente = ambiente === "produccion" ? "producción" : "homologación";

  // 1 y 2. Certificado, clave y vencimiento.
  let credenciales = null;
  try {
    credenciales = await leerCredenciales(dirCerts, ambiente);
    const { cert } = leerCertificado(credenciales.cert);
    const { clave } = leerClave(credenciales.key);
    const datos = datosCertificado(cert, ahora);
    if (!correspondenEntreSi(cert, clave)) {
      chequeos.push(
        chequeo(
          "certificado",
          "Certificado y clave cargados y correspondientes",
          false,
          "El certificado no corresponde a la clave privada guardada.",
          "En Configuración → Certificados subí el .crt junto con la .key con la que pediste ese certificado.",
        ),
      );
      credenciales = null;
    } else if (config.cuit && datos.cuit !== config.cuit) {
      chequeos.push(
        chequeo(
          "certificado",
          "Certificado y clave cargados y correspondientes",
          false,
          `El certificado es del CUIT ${datos.cuit} y el emisor configurado es ${config.cuit}.`,
          "Corregí el CUIT en Configuración o subí el certificado del emisor.",
        ),
      );
      credenciales = null;
    } else {
      chequeos.push(
        chequeo(
          "certificado",
          "Certificado y clave cargados y correspondientes",
          true,
          `Certificado de ${nombreAmbiente} del CUIT ${datos.cuit}${datos.alias ? ` (alias ${datos.alias})` : ""}.`,
        ),
      );
    }
    if (datos.vencido) {
      chequeos.push(
        chequeo(
          "vencimiento",
          "Vencimiento del certificado",
          false,
          `Venció el ${datos.vence}.`,
          "Pedí un certificado nuevo en ARCA y subilo en Configuración → Certificados.",
        ),
      );
      credenciales = null;
    } else {
      const pronto = datos.dias_para_vencer <= AVISO_VENCIMIENTO_DIAS;
      chequeos.push(
        chequeo(
          "vencimiento",
          "Vencimiento del certificado",
          true,
          `Vence el ${datos.vence} (faltan ${datos.dias_para_vencer} días)${pronto ? ": renovalo pronto." : "."}`,
        ),
      );
    }
  } catch (error) {
    chequeos.push(
      chequeo(
        "certificado",
        "Certificado y clave cargados y correspondientes",
        false,
        error.message,
        "Seguí el tutorial (partes 2 y 3) y subí el certificado y la clave en Configuración → Certificados.",
      ),
    );
    chequeos.push(
      chequeo(
        "vencimiento",
        "Vencimiento del certificado",
        false,
        "No hay un certificado para revisar.",
        "Primero cargá el certificado.",
      ),
    );
  }

  // 3 a 5. ARCA.
  const sinProbar = "No se probó: primero resolvé el certificado.";
  if (!credenciales || !config.cuit) {
    const motivo = !config.cuit
      ? "No se probó: falta el CUIT del emisor en Configuración."
      : sinProbar;
    for (const [id, titulo] of [
      ["servidor", "Conexión con ARCA"],
      ["wsaa", "Autenticación con ARCA (WSAA)"],
      ["punto_venta", "Punto de venta y último comprobante"],
    ]) {
      chequeos.push(
        chequeo(id, titulo, false, motivo, "Resolvé los puntos de arriba y volvé a verificar."),
      );
    }
  } else {
    const arca = crearArca({
      ambiente,
      cuit: config.cuit,
      cert: credenciales.cert,
      key: credenciales.key,
      contexto: { origen: "Verificar todo" },
    });

    try {
      const estado = await arca.getServerStatus();
      const ok = ["appServer", "dbServer", "authServer"].every(
        (k) => String(estado?.[k]).toUpperCase() === "OK",
      );
      chequeos.push(
        chequeo(
          "servidor",
          "Conexión con ARCA",
          ok,
          ok
            ? `Los servidores de ARCA (${nombreAmbiente}) responden bien.`
            : `ARCA responde con problemas: aplicación ${estado?.appServer}, base ${estado?.dbServer}, autenticación ${estado?.authServer}.`,
          "Es un problema de ARCA: esperá unos minutos y volvé a verificar.",
        ),
      );
    } catch (error) {
      const { mensaje, explicacion } = explicarExcepcion(error);
      chequeos.push(
        chequeo(
          "servidor",
          "Conexión con ARCA",
          false,
          `No se pudo conectar con ARCA: ${mensaje}`,
          explicacion,
        ),
      );
    }

    let puntos = null;
    try {
      const r = await arca.getSalesPoints();
      const errores = listaErrores(r?.errors).filter((e) => e.code !== 602); // 602 = sin resultados
      if (errores.length > 0)
        throw new Error(errores.map((e) => `(${e.code}) ${e.msg}`).join(" · "));
      const lista = r?.resultGet?.ptoVenta;
      puntos = lista == null ? [] : Array.isArray(lista) ? lista : [lista];
      chequeos.push(
        chequeo(
          "wsaa",
          "Autenticación con ARCA (WSAA)",
          true,
          "ARCA aceptó el certificado y dio el permiso de acceso a la facturación electrónica.",
        ),
      );
    } catch (error) {
      const { mensaje, explicacion } = explicarExcepcion(error);
      chequeos.push(
        chequeo(
          "wsaa",
          "Autenticación con ARCA (WSAA)",
          false,
          `ARCA no aceptó el ingreso: ${mensaje}`,
          explicacion,
        ),
      );
    }

    if (puntos === null) {
      chequeos.push(
        chequeo(
          "punto_venta",
          "Punto de venta y último comprobante",
          false,
          sinProbar.replace("el certificado", "la autenticación"),
          "Resolvé la autenticación y volvé a verificar.",
        ),
      );
    } else if (!config.punto_venta) {
      chequeos.push(
        chequeo(
          "punto_venta",
          "Punto de venta y último comprobante",
          false,
          "Falta el punto de venta en Configuración.",
          'Cargá el número del punto de venta "Factura Electrónica - Web Services" en Configuración.',
        ),
      );
    } else {
      const pv = Number(config.punto_venta);
      const punto = puntos.find((p) => Number(p.nro) === pv);
      const problemaPunto =
        puntos.length === 0
          ? ambiente === "produccion"
            ? `ARCA no tiene puntos de venta para web services en este CUIT.`
            : null // En homologación ARCA no lista puntos de venta: se prueba con el último comprobante.
          : !punto
            ? `El punto de venta ${pv} no está entre los habilitados para web services (${puntos.map((p) => p.nro).join(", ")}).`
            : String(punto.bloqueado).toUpperCase() === "S"
              ? `El punto de venta ${pv} está bloqueado en ARCA.`
              : punto.fechaBaja && String(punto.fechaBaja).toUpperCase() !== "NULL"
                ? `El punto de venta ${pv} está dado de baja (${punto.fechaBaja}).`
                : null;
      if (problemaPunto) {
        chequeos.push(
          chequeo(
            "punto_venta",
            "Punto de venta y último comprobante",
            false,
            problemaPunto,
            'En ARCA, "Administración de puntos de venta y domicilios": creá un punto de venta con el sistema "Factura Electrónica - Web Services" y cargá su número en Configuración.',
          ),
        );
      } else {
        try {
          const partes = [];
          for (const [tipo, nombre] of [
            [6, "Factura B"],
            [1, "Factura A"],
          ]) {
            const u = await arca.getLastVoucher(pv, tipo);
            const errores = listaErrores(u?.errors);
            if (errores.length > 0)
              throw new Error(errores.map((e) => `(${e.code}) ${e.msg}`).join(" · "));
            partes.push(`última ${nombre}: ${Number(u?.cbteNro ?? 0)}`);
          }
          chequeos.push(
            chequeo(
              "punto_venta",
              "Punto de venta y último comprobante",
              true,
              `Punto de venta ${pv} habilitado (${partes.join(", ")}).`,
            ),
          );
        } catch (error) {
          const { mensaje, explicacion } = explicarExcepcion(error);
          chequeos.push(
            chequeo(
              "punto_venta",
              "Punto de venta y último comprobante",
              false,
              `ARCA no dio el último comprobante del punto de venta ${pv}: ${mensaje}`,
              explicacion,
            ),
          );
        }
      }
    }
  }

  // 6. Supabase.
  try {
    const filas = await rpc("_facturacion_estado_base");
    const b = Array.isArray(filas) ? filas[0] : filas;
    const completa = Boolean(b?.configuracion_completa);
    chequeos.push(
      chequeo(
        "supabase",
        "Conexión con Supabase y lectura de ventas",
        completa,
        `${Number(b?.ventas_sin_facturar ?? 0)} ventas sin facturar, ${Number(b?.nc_pendientes ?? 0)} notas de crédito pendientes${
          completa ? "." : `. Falta en la configuración: ${(b?.faltan ?? []).join(", ")}.`
        }`,
        "Completá los datos del emisor en Configuración.",
      ),
    );
  } catch (error) {
    chequeos.push(
      chequeo(
        "supabase",
        "Conexión con Supabase y lectura de ventas",
        false,
        error.message,
        "Revisá FACTURACION_DB_URL (usuario facturacion_app y su contraseña) en el .env y que haya internet.",
      ),
    );
  }

  return chequeos;
}
