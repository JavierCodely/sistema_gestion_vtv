// Certificados de prueba (autofirmados con node-forge): nunca son de ARCA.
import forge from "node-forge";

/** CUIT válido al azar (prefijo 30). */
export function cuitAlAzar() {
  for (;;) {
    const base = `30${String(Math.floor(Math.random() * 1e8)).padStart(8, "0")}`;
    const pesos = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
    const suma = pesos.reduce((acc, p, i) => acc + p * Number(base[i]), 0);
    let dv = 11 - (suma % 11);
    if (dv === 11) dv = 0;
    if (dv !== 10) return `${base}${dv}`;
  }
}

/**
 * Par de prueba: clave RSA + certificado con serialNumber "CUIT <cuit>".
 * @returns {{certPem: string, clavePem: string}}
 */
export function generarPar({ cuit, alias = "prueba", dias = 365, desdeDias = -1, claves } = {}) {
  const par = claves ?? forge.pki.rsa.generateKeyPair({ bits: 1024, e: 0x10001 });
  const cert = forge.pki.createCertificate();
  cert.publicKey = par.publicKey;
  cert.serialNumber = "01";
  const ahora = Date.now();
  cert.validity.notBefore = new Date(ahora + desdeDias * 86_400_000);
  cert.validity.notAfter = new Date(ahora + dias * 86_400_000);
  const subject = [
    { shortName: "C", value: "AR" },
    { shortName: "O", value: "Prueba" },
    { shortName: "CN", value: alias },
    { type: "2.5.4.5", value: `CUIT ${cuit}` },
  ];
  cert.setSubject(subject);
  cert.setIssuer(subject);
  cert.sign(par.privateKey, forge.md.sha256.create());
  return {
    certPem: forge.pki.certificateToPem(cert),
    clavePem: forge.pki.privateKeyToPem(par.privateKey),
    claves: par,
  };
}
