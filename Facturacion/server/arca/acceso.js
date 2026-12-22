// ARCA del ambiente configurado, con su certificado de certs/<ambiente>/ (lo usan la app y el script
// de prueba). 409 si falta el certificado, venció o es de otro CUIT.
import { ErrorHttp } from "../errores-http.js";
import { datosCertificado, leerCertificado, leerCredenciales } from "./certificados.js";
import { conLimiteDeTiempo, crearArcaReal, TIMEOUT_ARCA_POR_DEFECTO } from "./cliente.js";
import { conRegistro } from "../registro-vivo.js";

/**
 * Toda llamada a ARCA (emisión, verificación, padrón) tiene límite de tiempo (`timeoutMs`, 90 s por
 * defecto; ARCA_TIMEOUT_MS en el .env).
 * Cada llamada se publica en el log en vivo (`registro`, opcional) con `contexto`: quién, desde dónde
 * (origen) y para qué emisión. El límite de tiempo va adentro: un "no respondió" también se ve.
 * @param {{dirCerts: string, crearArca?: (o: {ambiente, cuit, cert, key}) => object, timeoutMs?: number, registro?: object}} opciones
 * @returns {{fabricaArca: Function, obtenerArca: (config: object, contexto?: object) => Promise<object>}}
 */
export function crearAccesoArca({
  dirCerts,
  crearArca,
  timeoutMs = TIMEOUT_ARCA_POR_DEFECTO,
  registro,
}) {
  const base = crearArca ?? ((o) => crearArcaReal({ ...o, dirCerts }));
  const fabricaArca = ({ contexto, ...o }) =>
    conRegistro(conLimiteDeTiempo(base(o), timeoutMs), registro, {
      ambiente: o.ambiente,
      cuit: o.cuit,
      ...contexto,
    });
  async function obtenerArca(config, contexto = {}) {
    const { cert, key } = await leerCredenciales(dirCerts, config.ambiente);
    const datos = datosCertificado(leerCertificado(cert).cert);
    if (config.cuit && datos.cuit && datos.cuit !== config.cuit) {
      throw new ErrorHttp(
        409,
        `El certificado cargado es del CUIT ${datos.cuit} y el emisor configurado es ${config.cuit}: subí el certificado del emisor`,
      );
    }
    if (datos.vencido)
      throw new ErrorHttp(
        409,
        `El certificado venció el ${datos.vence}: pedí uno nuevo en ARCA y subilo en Configuración`,
      );
    return fabricaArca({ ambiente: config.ambiente, cuit: config.cuit, cert, key, contexto });
  }
  return { fabricaArca, obtenerArca };
}
