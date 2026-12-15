// Certificados de ARCA: clave privada + pedido (CSR) con node-forge, validación del .crt y de la .key.
// Todo queda en certs/<ambiente>/ (fuera de git). El contenido de la clave nunca va a la base ni a
// los logs; solo se descarga a pedido del usuario para la copia de seguridad.
import fs from "node:fs/promises";
import path from "node:path";
import forge from "node-forge";
import { ErrorHttp } from "../errores-http.js";

export const AMBIENTES = ["homologacion", "produccion"];
export const ARCHIVOS = { clave: "clave.key", csr: "pedido.csr", certificado: "certificado.crt" };

const ALIAS_VALIDO = /^[A-Za-z0-9]{1,50}$/;

export function validarAmbiente(ambiente) {
  if (!AMBIENTES.includes(ambiente)) {
    throw new ErrorHttp(400, "Elegí el ambiente: homologación o producción");
  }
  return ambiente;
}

function dirAmbiente(dirCerts, ambiente) {
  return path.join(dirCerts, validarAmbiente(ambiente));
}

async function leerSiExiste(archivo) {
  try {
    return await fs.readFile(archivo, "utf8");
  } catch (error) {
    if (error.code === "ENOENT") return null;
    throw error;
  }
}

/** CUIT del atributo serialNumber ("CUIT 20123456789") de un subject de forge. */
function cuitDeSubject(subject) {
  const atributo = subject.getField({ type: "2.5.4.5" });
  const valor = String(atributo?.value ?? "");
  const m = valor.match(/(\d{11})/);
  return m ? m[1] : null;
}

function aliasDeSubject(subject) {
  return subject.getField("CN")?.value ?? null;
}

/** Lee el primer certificado de un texto PEM (o tira 400 con un mensaje claro). */
export function leerCertificado(pem) {
  const texto = String(pem ?? "");
  const m = texto.match(/-----BEGIN CERTIFICATE-----[\s\S]+?-----END CERTIFICATE-----/);
  if (!m) {
    throw new ErrorHttp(
      400,
      "El archivo no es un certificado: tiene que empezar con -----BEGIN CERTIFICATE----- (es el .crt que te dio ARCA)",
    );
  }
  try {
    return { pem: `${m[0]}\n`, cert: forge.pki.certificateFromPem(m[0]) };
  } catch {
    throw new ErrorHttp(
      400,
      "No se pudo leer el certificado: revisá que sea el .crt que te dio ARCA, completo",
    );
  }
}

/** Lee una clave privada RSA en PEM (PKCS#1 o PKCS#8, sin contraseña). */
export function leerClave(pem) {
  const texto = String(pem ?? "");
  const m = texto.match(
    /-----BEGIN (RSA )?PRIVATE KEY-----[\s\S]+?-----END (RSA )?PRIVATE KEY-----/,
  );
  if (!m) {
    if (/ENCRYPTED PRIVATE KEY/.test(texto)) {
      throw new ErrorHttp(
        400,
        "La clave tiene contraseña: generala sin contraseña (como en el tutorial)",
      );
    }
    throw new ErrorHttp(
      400,
      "El archivo no es una clave privada: tiene que empezar con -----BEGIN PRIVATE KEY----- o -----BEGIN RSA PRIVATE KEY-----",
    );
  }
  try {
    return { pem: `${m[0]}\n`, clave: forge.pki.privateKeyFromPem(m[0]) };
  } catch {
    throw new ErrorHttp(
      400,
      "No se pudo leer la clave privada: revisá que sea el archivo .key completo",
    );
  }
}

/** ¿La clave privada corresponde a la clave pública del certificado? */
export function correspondenEntreSi(cert, clave) {
  const publica = cert.publicKey;
  return Boolean(publica?.n && clave?.n && publica.n.equals(clave.n) && publica.e.equals(clave.e));
}

/** Datos públicos de un certificado: CUIT, alias, vencimiento, días para vencer. */
export function datosCertificado(cert, ahora = new Date()) {
  const vence = cert.validity.notAfter;
  return {
    cuit: cuitDeSubject(cert.subject),
    alias: aliasDeSubject(cert.subject),
    vence: vence.toISOString().slice(0, 10),
    desde: cert.validity.notBefore.toISOString().slice(0, 10),
    dias_para_vencer: Math.floor((vence.getTime() - ahora.getTime()) / 86_400_000),
    vencido: vence.getTime() <= ahora.getTime(),
  };
}

/**
 * Genera clave RSA 2048 + CSR con /C=AR/O=<razón social>/CN=<alias>/serialNumber=CUIT <cuit>.
 * Devuelve los PEM (no escribe nada).
 */
export function generarClaveYCsr({ cuit, razonSocial, alias }) {
  if (!/^\d{11}$/.test(String(cuit ?? ""))) {
    throw new ErrorHttp(409, "Cargá el CUIT del emisor en Configuración antes de generar la clave");
  }
  if (!razonSocial) {
    throw new ErrorHttp(
      409,
      "Cargá la razón social del emisor en Configuración antes de generar la clave",
    );
  }
  if (!ALIAS_VALIDO.test(String(alias ?? ""))) {
    throw new ErrorHttp(
      400,
      "El alias va sin espacios ni símbolos (solo letras y números, hasta 50)",
    );
  }
  const claves = forge.pki.rsa.generateKeyPair({ bits: 2048, e: 0x10001 });
  const csr = forge.pki.createCertificationRequest();
  csr.publicKey = claves.publicKey;
  csr.setSubject([
    { shortName: "C", value: "AR" },
    { shortName: "O", value: String(razonSocial) },
    { shortName: "CN", value: String(alias) },
    { type: "2.5.4.5", value: `CUIT ${cuit}` },
  ]);
  csr.sign(claves.privateKey, forge.md.sha256.create());
  return {
    clavePem: forge.pki.privateKeyToPem(claves.privateKey),
    csrPem: forge.pki.certificationRequestToPem(csr),
  };
}

/** Estado de un ambiente (sin contenido de archivos). */
export async function estadoAmbiente(dirCerts, ambiente, ahora = new Date()) {
  const dir = dirAmbiente(dirCerts, ambiente);
  const [clave, csr, crt] = await Promise.all([
    leerSiExiste(path.join(dir, ARCHIVOS.clave)),
    leerSiExiste(path.join(dir, ARCHIVOS.csr)),
    leerSiExiste(path.join(dir, ARCHIVOS.certificado)),
  ]);
  const estado = {
    clave_generada: clave !== null,
    csr: csr !== null,
    certificado: false,
    cuit: null,
    vence: null,
    alias: null,
    dias_para_vencer: null,
  };
  if (csr) {
    try {
      const pedido = forge.pki.certificationRequestFromPem(csr);
      estado.alias = aliasDeSubject(pedido.subject);
      estado.cuit = cuitDeSubject(pedido.subject);
    } catch {
      // Un CSR ilegible no impide mostrar lo demás.
    }
  }
  if (crt) {
    try {
      const { cert } = leerCertificado(crt);
      const datos = datosCertificado(cert, ahora);
      Object.assign(estado, {
        certificado: true,
        cuit: datos.cuit,
        vence: datos.vence,
        alias: datos.alias ?? estado.alias,
        dias_para_vencer: datos.dias_para_vencer,
      });
    } catch {
      estado.certificado = false;
    }
  }
  return estado;
}

/** Mueve los archivos actuales a certs/<ambiente>/anteriores/<fecha>/ (nunca se borra una clave). */
async function guardarAnteriores(dir) {
  const existentes = [];
  for (const nombre of Object.values(ARCHIVOS)) {
    if ((await leerSiExiste(path.join(dir, nombre))) !== null) existentes.push(nombre);
  }
  if (existentes.length === 0) return;
  const destino = path.join(dir, "anteriores", new Date().toISOString().replace(/[:.]/g, "-"));
  await fs.mkdir(destino, { recursive: true });
  for (const nombre of existentes) {
    await fs.rename(path.join(dir, nombre), path.join(destino, nombre));
  }
}

async function escribirPrivado(archivo, contenido) {
  await fs.writeFile(archivo, contenido, { encoding: "utf8", mode: 0o600 });
}

/** Genera y guarda clave + CSR del ambiente (los anteriores quedan en anteriores/). */
export async function generarYGuardar(dirCerts, { ambiente, alias, cuit, razonSocial }) {
  const dir = dirAmbiente(dirCerts, ambiente);
  const { clavePem, csrPem } = generarClaveYCsr({ cuit, razonSocial, alias });
  await fs.mkdir(dir, { recursive: true });
  await guardarAnteriores(dir);
  await escribirPrivado(path.join(dir, ARCHIVOS.clave), clavePem);
  await escribirPrivado(path.join(dir, ARCHIVOS.csr), csrPem);
  return { csr: csrPem };
}

/**
 * Valida y guarda el certificado (y la clave, si se manda). Reglas: el par corresponde, el certificado
 * no está vencido y su CUIT (serialNumber) es el del emisor configurado.
 */
export async function subirCertificado(
  dirCerts,
  { ambiente, certificado, clave, cuitEmisor, ahora = new Date() },
) {
  const dir = dirAmbiente(dirCerts, ambiente);
  const { pem: certPem, cert } = leerCertificado(certificado);
  let clavePem;
  let claveObj;
  if (clave != null && String(clave).trim() !== "") {
    ({ pem: clavePem, clave: claveObj } = leerClave(clave));
  } else {
    const existente = await leerSiExiste(path.join(dir, ARCHIVOS.clave));
    if (!existente) {
      throw new ErrorHttp(
        400,
        "Falta la clave privada (.key): generala en esta app o subila junto con el certificado",
      );
    }
    ({ clave: claveObj } = leerClave(existente));
  }
  if (!correspondenEntreSi(cert, claveObj)) {
    throw new ErrorHttp(
      409,
      clavePem
        ? "El certificado no corresponde a esa clave privada: subí la clave .key con la que pediste este certificado"
        : "El certificado no corresponde a la clave generada en esta app para este ambiente: subí también la clave .key con la que lo pediste",
    );
  }
  const datos = datosCertificado(cert, ahora);
  if (datos.vencido) {
    throw new ErrorHttp(409, `El certificado venció el ${datos.vence}: pedí uno nuevo en ARCA`);
  }
  if (cert.validity.notBefore.getTime() > ahora.getTime() + 86_400_000) {
    throw new ErrorHttp(409, "El certificado todavía no está vigente: revisá la fecha de la PC");
  }
  if (!datos.cuit) {
    throw new ErrorHttp(
      409,
      "El certificado no tiene el CUIT (serialNumber=CUIT …): no es un certificado de ARCA para facturar",
    );
  }
  if (cuitEmisor && datos.cuit !== String(cuitEmisor)) {
    throw new ErrorHttp(
      409,
      `El certificado es del CUIT ${datos.cuit} y el emisor configurado es ${cuitEmisor}: subí el certificado del emisor`,
    );
  }
  await fs.mkdir(dir, { recursive: true });
  if (clavePem) {
    // La clave nueva reemplaza a la anterior: la anterior queda en anteriores/.
    const anterior = await leerSiExiste(path.join(dir, ARCHIVOS.clave));
    if (anterior !== null && anterior.trim() !== clavePem.trim()) await guardarAnteriores(dir);
    await escribirPrivado(path.join(dir, ARCHIVOS.clave), clavePem);
  }
  await escribirPrivado(path.join(dir, ARCHIVOS.certificado), certPem);
  return estadoAmbiente(dirCerts, ambiente, ahora);
}

/** Certificado y clave del ambiente para el SDK (o 409 si faltan). Nunca se devuelven al navegador. */
export async function leerCredenciales(dirCerts, ambiente) {
  const dir = dirAmbiente(dirCerts, ambiente);
  const [cert, key] = await Promise.all([
    leerSiExiste(path.join(dir, ARCHIVOS.certificado)),
    leerSiExiste(path.join(dir, ARCHIVOS.clave)),
  ]);
  const nombre = ambiente === "produccion" ? "producción" : "homologación";
  if (!cert || !key) {
    throw new ErrorHttp(
      409,
      `Falta cargar el certificado y la clave de ${nombre}: andá a Configuración → Certificados`,
    );
  }
  return { cert, key };
}

/** Archivo para descargar (pedido.csr o clave.key). */
export async function leerArchivoDescarga(dirCerts, ambiente, archivo) {
  if (archivo !== ARCHIVOS.csr && archivo !== ARCHIVOS.clave) {
    throw new ErrorHttp(404, "Ese archivo no existe");
  }
  const contenido = await leerSiExiste(path.join(dirAmbiente(dirCerts, ambiente), archivo));
  if (contenido === null) {
    throw new ErrorHttp(
      404,
      archivo === ARCHIVOS.csr
        ? "Todavía no generaste el pedido (CSR)"
        : "Todavía no hay una clave para este ambiente",
    );
  }
  return contenido;
}
