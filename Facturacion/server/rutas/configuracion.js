// Estado general, configuración del emisor y cambio de ambiente.
import { AMBIENTES, estadoAmbiente } from "../arca/certificados.js";
import { ErrorHttp } from "../errores-http.js";
import * as mapear from "../mapeos.js";
import { cuerpo } from "../validar.js";

const CAMPOS_EDITABLES = [
  "cuit",
  "razon_social",
  "domicilio",
  "iibb",
  "inicio_actividades",
  "condicion_iva",
  "punto_venta",
  "papel_mm",
  "logo",
  "impresora_modo",
  "agente_url",
  "impresora_nombre",
  "tope_identificacion",
];
// Campos que el navegador puede devolver tal cual los recibió (se ignoran).
const CAMPOS_SOLO_LECTURA = [
  "ambiente",
  "actualizado_en",
  "actualizado_por",
  "actualizado_por_nombre",
  "completa",
  "faltan",
];

export const FRASE_PRODUCCION = "Las facturas tendrán validez fiscal";

/** Qué falta para facturar (claves que entiende el asistente del tutorial). */
export function faltantes(config, certificado) {
  const faltan = new Set(config.faltan ?? []);
  const falta = [];
  if (["CUIT", "Razón social", "Domicilio", "Inicio de actividades"].some((f) => faltan.has(f)))
    falta.push("emisor");
  if (faltan.has("Punto de venta")) falta.push("punto_venta");
  if (!certificado?.certificado || certificado.dias_para_vencer < 0) falta.push("certificado");
  if (config.impresora_modo === "agente" && !config.impresora_nombre) falta.push("impresora");
  return falta;
}

export function rutasConfiguracion(router, { rpc, dirCerts, exigir, recordarAgente }) {
  async function leerConfig() {
    const config = mapear.configuracion(await rpc("_facturacion_config"));
    recordarAgente(config.agente_url);
    return config;
  }

  router.get("/api/estado", exigir, async (_req, res) => {
    const config = await leerConfig();
    const cert = await estadoAmbiente(dirCerts, config.ambiente);
    res.json({
      ambiente: config.ambiente,
      configuracion_completa: config.completa,
      certificado: cert.certificado
        ? {
            cargado: true,
            vence: cert.vence,
            cuit: cert.cuit,
            dias_para_vencer: cert.dias_para_vencer,
          }
        : null,
      falta: faltantes(config, cert),
    });
  });

  router.get("/api/configuracion", exigir, async (_req, res) => {
    res.json(await leerConfig());
  });

  router.put("/api/configuracion", exigir, async (req, res) => {
    // Solo un admin configura (la RPC también lo exige); se pregunta primero para que un facturador
    // que no es admin reciba siempre el mismo 403, antes de cualquier validación de los datos.
    await rpc("_facturacion_exigir_admin", { p_usuario_id: req.usuario.id });
    const datos = cuerpo(req);
    const pDatos = {};
    for (const [clave, valor] of Object.entries(datos)) {
      if (CAMPOS_SOLO_LECTURA.includes(clave)) continue;
      if (!CAMPOS_EDITABLES.includes(clave))
        throw new ErrorHttp(400, `Dato de configuración desconocido: ${clave}`);
      pDatos[clave] = valor;
    }
    if (typeof pDatos.cuit === "string") pDatos.cuit = pDatos.cuit.replace(/\D/g, "");
    const config = mapear.configuracion(
      await rpc("_facturacion_guardar_config", { p_datos: pDatos, p_usuario_id: req.usuario.id }),
    );
    recordarAgente(config.agente_url);
    res.json(config);
  });

  router.post("/api/configuracion/ambiente", exigir, async (req, res) => {
    const { ambiente, confirmacion } = cuerpo(req);
    await rpc("_facturacion_exigir_admin", { p_usuario_id: req.usuario.id });
    if (!AMBIENTES.includes(ambiente))
      throw new ErrorHttp(400, "Elegí el ambiente: homologación (pruebas) o producción");
    if (ambiente === "produccion") {
      if (confirmacion !== FRASE_PRODUCCION) {
        throw new ErrorHttp(
          409,
          `Para pasar a producción confirmá escribiendo exactamente: ${FRASE_PRODUCCION}`,
        );
      }
      const actual = await leerConfig();
      const cert = await estadoAmbiente(dirCerts, "produccion");
      if (actual.ambiente !== "produccion") {
        if (!cert.certificado) {
          throw new ErrorHttp(
            409,
            "Antes de pasar a producción cargá el certificado y la clave de producción (Configuración → Certificados)",
          );
        }
        if (cert.dias_para_vencer < 0)
          throw new ErrorHttp(
            409,
            `El certificado de producción venció el ${cert.vence}: cargá uno nuevo`,
          );
        if (actual.cuit && cert.cuit !== actual.cuit) {
          throw new ErrorHttp(
            409,
            `El certificado de producción es del CUIT ${cert.cuit} y el emisor es ${actual.cuit}`,
          );
        }
      }
    }
    const config = mapear.configuracion(
      await rpc("_facturacion_cambiar_ambiente", {
        p_ambiente: ambiente,
        p_confirmacion: typeof confirmacion === "string" ? confirmacion : null,
        p_usuario_id: req.usuario.id,
      }),
    );
    res.json(config);
  });
}
