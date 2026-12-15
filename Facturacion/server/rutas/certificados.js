// Certificados por ambiente: generar clave + CSR, descargar (copia de seguridad) y subir el .crt.
// Generar la clave, descargarla y subir el certificado son de un ADMIN y quedan en la auditoría
// (migración 61): la BD lo exige con _facturacion_exigir_admin / _facturacion_auditar.
import * as certs from "../arca/certificados.js";
import { ErrorHttp } from "../errores-http.js";
import { cuerpo } from "../validar.js";

export function rutasCertificados(router, { rpc, dirCerts, exigir }) {
  const exigirAdmin = (req) => rpc("_facturacion_exigir_admin", { p_usuario_id: req.usuario.id });
  const auditar = (req, accion, ambiente) =>
    rpc("_facturacion_auditar", {
      p_usuario_id: req.usuario.id,
      p_accion: accion,
      p_ambiente: ambiente,
    });

  router.get("/api/certificados", exigir, async (_req, res) => {
    const [homologacion, produccion] = await Promise.all(
      certs.AMBIENTES.map((a) => certs.estadoAmbiente(dirCerts, a)),
    );
    res.json({ homologacion, produccion });
  });

  router.post("/api/certificados/generar", exigir, async (req, res) => {
    const { ambiente, alias } = cuerpo(req);
    certs.validarAmbiente(ambiente);
    await exigirAdmin(req);
    const config = await rpc("_facturacion_config");
    const { csr } = await certs.generarYGuardar(dirCerts, {
      ambiente,
      alias: typeof alias === "string" ? alias.trim() : alias,
      cuit: config?.cuit,
      razonSocial: config?.razon_social,
    });
    await auditar(req, "generar_clave", ambiente);
    res.json({ csr });
  });

  router.get("/api/certificados/:ambiente/:archivo", exigir, async (req, res) => {
    const { ambiente, archivo } = req.params;
    certs.validarAmbiente(ambiente);
    const esClave = archivo.endsWith(".key");
    if (esClave) await exigirAdmin(req);
    const contenido = await certs.leerArchivoDescarga(dirCerts, ambiente, archivo);
    // La clave sale de esta PC: queda registrado quién la descargó (después de leerla, así un
    // archivo inexistente no deja una descarga que no pasó).
    if (esClave) await auditar(req, "descargar_clave", ambiente);
    res.set({
      "Content-Type": esClave ? "application/x-pem-file" : "application/pkcs10",
      "Content-Disposition": `attachment; filename="${ambiente}-${archivo}"`,
      "Cache-Control": "no-store",
    });
    res.send(contenido);
  });

  router.post("/api/certificados/subir", exigir, async (req, res) => {
    const { ambiente, certificado, clave } = cuerpo(req);
    certs.validarAmbiente(ambiente);
    if (typeof certificado !== "string" || !certificado.trim()) {
      throw new ErrorHttp(400, "Elegí el archivo .crt que descargaste de ARCA");
    }
    if (clave != null && typeof clave !== "string")
      throw new ErrorHttp(400, "La clave tiene que ser el texto del archivo .key");
    await exigirAdmin(req);
    const config = await rpc("_facturacion_config");
    const resultado = await certs.subirCertificado(dirCerts, {
      ambiente,
      certificado,
      clave,
      cuitEmisor: config?.cuit ?? null,
    });
    await auditar(req, "subir_certificado", ambiente);
    res.json(resultado);
  });
}
