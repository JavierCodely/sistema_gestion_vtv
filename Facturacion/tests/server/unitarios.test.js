// Unitarios del servidor: errores de ARCA, certificados, padrón, cola, armado del comprobante,
// configuración (.env fuera del proyecto, rol facturacion_app) y el llamador de RPC.
// Sin red, sin base y sin ARCA.
import { test, describe } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import forge from "node-forge";
import * as certs from "../../server/arca/certificados.js";
import {
  buscarError,
  explicar,
  explicarExcepcion,
  sanear,
  tablaErrores,
} from "../../server/arca/errores.js";
import {
  buscarEnPadron,
  condicionEstimada,
  cuitValido,
  datosDePadron,
} from "../../server/arca/padron.js";
import {
  aFechaArca,
  armarComprobante,
  coincide,
  crearCola,
  deFechaArca,
  hoyArgentina,
  validarComprobante,
} from "../../server/arca/emisor.js";
import { listaErrores } from "../../server/arca/cliente.js";
import { avisosDeVariablesViejas, leerConfig, validarUrlBd } from "../../server/config.js";
import {
  errorDeRpc,
  MENSAJE_BD_CREDENCIALES,
  MENSAJE_BD_SSL,
  MENSAJE_SIN_CONEXION,
} from "../../server/errores-http.js";
import { cargarEnv, rutaEnv } from "../../server/archivo-env.js";
import { crearRpc, firmasDe, opcionesPool, sqlDeLlamada } from "../../server/base-datos.js";
import { dirBase, dirCertsPorDefecto, prepararDirPrivado } from "../../server/dir-certs.js";
import { limpiar } from "../../server/registro-vivo.js";
import { vencimientoDe } from "../../server/auth.js";
import { completarEnv, prepararEnv } from "../../scripts/configurar.js";
import { emision, emisionDetalle, venta } from "../../server/mapeos.js";
import { capturasDisponibles, politicaSeguridad } from "../../server/app.js";
import { cuitAlAzar, generarPar } from "./_certificados.js";

describe("errores de ARCA", () => {
  test("la tabla trae código, título, explicación y solución, sin expresiones internas", () => {
    const tabla = tablaErrores();
    assert.ok(tabla.length >= 20);
    for (const fila of tabla) {
      assert.deepEqual(Object.keys(fila).sort(), ["codigo", "explicacion", "solucion", "titulo"]);
      assert.ok(fila.explicacion.length > 10 && fila.solucion.length > 10);
    }
    for (const codigo of [
      "10016",
      "10048",
      "10242",
      "10243",
      "10246",
      "10004",
      "11002",
      "cms.cert.untrusted",
      "coe.notAuthorized",
      "coe.alreadyAuthenticated",
      "certificado_vencido",
    ]) {
      assert.ok(
        tabla.some((f) => f.codigo === codigo),
        `falta ${codigo}`,
      );
    }
  });

  test("reconoce por código y por texto", () => {
    assert.equal(buscarError({ codigo: 10246 }).codigo, "10246");
    assert.equal(
      buscarError({ texto: "El CEE ya posee un TA valido para el acceso al WSN solicitado" })
        .codigo,
      "coe.alreadyAuthenticated",
    );
    assert.equal(
      buscarError({ texto: "Certificado no emitido por AC de confianza" }).codigo,
      "cms.cert.untrusted",
    );
    assert.equal(
      buscarError({ texto: "Computador no autorizado a acceder al servicio" }).codigo,
      "coe.notAuthorized",
    );
    assert.equal(buscarError({ codigo: 99999, texto: "nada que ver" }), null);
  });

  test("explicar une errores, observaciones y códigos dentro del mensaje", () => {
    const texto = explicar({
      errores: [{ code: 10048, msg: "x" }],
      observaciones: [{ Code: 10243, Msg: "y" }],
    });
    assert.match(texto, /total/i);
    assert.match(texto, /condición frente al IVA/i);
    assert.match(
      explicar({ mensaje: "ARCA no dio el último número: (11002) Punto de venta no habilitado" }),
      /punto de venta/i,
    );
    assert.match(explicar({ errores: [{ code: 1, msg: "raro" }] }), /ARCA no aceptó/);
    assert.equal(explicar({}), null);
  });

  test("las excepciones de red se explican y nunca filtran PEM ni token", () => {
    const e = new Error(
      "socket hang up -----BEGIN PRIVATE KEY-----\nMIIabc\n-----END PRIVATE KEY----- <token>abcdef</token>",
    );
    e.code = "ECONNRESET";
    const { mensaje, explicacion } = explicarExcepcion(e);
    assert.doesNotMatch(mensaje, /MIIabc|abcdef/);
    assert.match(explicacion, /internet/);
    assert.doesNotMatch(
      sanear('{"token":"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"}'),
      /AAAAAAAAAAAAAAAAAAAA/,
    );
  });

  test("token y sign tapados también con prefijo, atributos, mayúsculas, escapados y en JSON", () => {
    const casos = [
      "<token>SECRETO1</token>",
      '<a:token xmlns:a="http://wsaa.view.sua.dvadac.desein.afip.gov">SECRETO2</a:token>',
      '<ns1:sign attr="1">SECRETO3</ns1:sign>',
      "<Token>SECRETO4</TOKEN>",
      "&lt;token&gt;SECRETO5&lt;/token&gt;",
      '&lt;wsaa:sign id="x"&gt;SECRETO6&lt;/wsaa:sign&gt;',
      `"a:token": "SECRETO7${"A".repeat(30)}"`,
      "<credentials>\n  <token>\nSECRETO8\n</token>\n  <sign>SECRETO9</sign>\n</credentials>",
    ];
    for (const caso of casos) {
      for (const tapar of [sanear, limpiar]) {
        const r = tapar(caso);
        assert.doesNotMatch(r, /SECRETO/, `${tapar.name}: ${caso}`);
        assert.match(r, /\[oculto\]/);
      }
    }
    // Lo que solo se parece no se toca.
    assert.equal(sanear("<tokenizer>ok</tokenizer>"), "<tokenizer>ok</tokenizer>");
    assert.equal(sanear("<signature>ok</signature>"), "<signature>ok</signature>");
    // La contraseña de una cadena de conexión tampoco sale.
    assert.equal(
      sanear("conectando a postgresql://facturacion_app.ref:Clave123@pooler:6543/postgres"),
      "conectando a postgresql://facturacion_app.ref:[oculto]@pooler:6543/postgres",
    );
  });

  test("listaErrores normaliza las formas del SDK", () => {
    assert.deepEqual(listaErrores({ err: [{ code: 1, msg: "a" }] }), [{ code: 1, msg: "a" }]);
    assert.deepEqual(listaErrores({ Err: { Code: 2, Msg: "b" } }), [{ code: 2, msg: "b" }]);
    assert.deepEqual(listaErrores(undefined), []);
  });
});

describe("certificados", () => {
  test("genera clave RSA 2048 y CSR con C, O, CN y serialNumber=CUIT", () => {
    const { clavePem, csrPem } = certs.generarClaveYCsr({
      cuit: "30712345675",
      razonSocial: "Planta VTV SA",
      alias: "vtvhomo",
    });
    const csr = forge.pki.certificationRequestFromPem(csrPem);
    assert.ok(csr.verify());
    assert.equal(csr.subject.getField("C").value, "AR");
    assert.equal(csr.subject.getField("O").value, "Planta VTV SA");
    assert.equal(csr.subject.getField("CN").value, "vtvhomo");
    assert.equal(csr.subject.getField({ type: "2.5.4.5" }).value, "CUIT 30712345675");
    assert.equal(forge.pki.privateKeyFromPem(clavePem).n.bitLength(), 2048);
  });

  test("rechaza alias con símbolos y falta de CUIT o razón social", () => {
    assert.throws(
      () => certs.generarClaveYCsr({ cuit: "30712345675", razonSocial: "X", alias: "con espacio" }),
      { status: 400 },
    );
    assert.throws(() => certs.generarClaveYCsr({ cuit: null, razonSocial: "X", alias: "a" }), {
      status: 409,
    });
    assert.throws(
      () => certs.generarClaveYCsr({ cuit: "30712345675", razonSocial: "", alias: "a" }),
      { status: 409 },
    );
  });

  test("subir: valida par, CUIT y vencimiento; la clave anterior queda en anteriores/", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "certs-"));
    try {
      const cuit = cuitAlAzar();
      const bueno = generarPar({ cuit, alias: "uno" });
      const otro = generarPar({ cuit, alias: "dos" });
      // Sin clave ni clave generada: 400.
      await assert.rejects(
        certs.subirCertificado(dir, {
          ambiente: "homologacion",
          certificado: bueno.certPem,
          cuitEmisor: cuit,
        }),
        { status: 400 },
      );
      // Clave que no corresponde: 409.
      await assert.rejects(
        certs.subirCertificado(dir, {
          ambiente: "homologacion",
          certificado: bueno.certPem,
          clave: otro.clavePem,
          cuitEmisor: cuit,
        }),
        (e) => e.status === 409 && /no corresponde/.test(e.message),
      );
      // CUIT distinto del emisor: 409.
      await assert.rejects(
        certs.subirCertificado(dir, {
          ambiente: "homologacion",
          certificado: bueno.certPem,
          clave: bueno.clavePem,
          cuitEmisor: "20111111112",
        }),
        (e) => e.status === 409 && /CUIT/.test(e.message),
      );
      // Vencido: 409.
      const vencido = generarPar({ cuit, dias: -1, desdeDias: -30 });
      await assert.rejects(
        certs.subirCertificado(dir, {
          ambiente: "homologacion",
          certificado: vencido.certPem,
          clave: vencido.clavePem,
          cuitEmisor: cuit,
        }),
        (e) => e.status === 409 && /venció/.test(e.message),
      );
      // Texto que no es PEM: 400.
      await assert.rejects(
        certs.subirCertificado(dir, {
          ambiente: "homologacion",
          certificado: "hola",
          cuitEmisor: cuit,
        }),
        { status: 400 },
      );
      // Bien.
      const estado = await certs.subirCertificado(dir, {
        ambiente: "homologacion",
        certificado: bueno.certPem,
        clave: bueno.clavePem,
        cuitEmisor: cuit,
      });
      assert.equal(estado.certificado, true);
      assert.equal(estado.clave_generada, true);
      assert.equal(estado.cuit, cuit);
      assert.equal(estado.alias, "uno");
      assert.ok(estado.dias_para_vencer >= 363);
      // Sin clave: usa la guardada.
      const otraVez = await certs.subirCertificado(dir, {
        ambiente: "homologacion",
        certificado: bueno.certPem,
        cuitEmisor: cuit,
      });
      assert.equal(otraVez.certificado, true);
      // Una clave nueva manda la anterior a anteriores/.
      await certs.subirCertificado(dir, {
        ambiente: "homologacion",
        certificado: otro.certPem,
        clave: otro.clavePem,
        cuitEmisor: cuit,
      });
      const anteriores = await fs.readdir(path.join(dir, "homologacion", "anteriores"));
      assert.equal(anteriores.length, 1);
      const cred = await certs.leerCredenciales(dir, "homologacion");
      assert.equal(cred.key.trim(), otro.clavePem.trim());
      // El otro ambiente no tiene nada.
      await assert.rejects(certs.leerCredenciales(dir, "produccion"), { status: 409 });
      await assert.rejects(certs.leerArchivoDescarga(dir, "produccion", "clave.key"), {
        status: 404,
      });
      await assert.rejects(certs.leerArchivoDescarga(dir, "homologacion", "certificado.crt"), {
        status: 404,
      });
      assert.throws(() => certs.validarAmbiente("../x"), { status: 400 });
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  });

  test("generarYGuardar escribe clave y CSR y el estado lo muestra", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "certs-"));
    try {
      const { csr } = await certs.generarYGuardar(dir, {
        ambiente: "produccion",
        alias: "vtvprod",
        cuit: "30712345675",
        razonSocial: "Planta",
      });
      assert.match(csr, /BEGIN CERTIFICATE REQUEST/);
      const estado = await certs.estadoAmbiente(dir, "produccion");
      assert.deepEqual(
        {
          clave: estado.clave_generada,
          csr: estado.csr,
          cert: estado.certificado,
          alias: estado.alias,
          cuit: estado.cuit,
        },
        { clave: true, csr: true, cert: false, alias: "vtvprod", cuit: "30712345675" },
      );
      assert.match(await certs.leerArchivoDescarga(dir, "produccion", "clave.key"), /PRIVATE KEY/);
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  });
});

describe("padrón", () => {
  test("CUIT: dígito verificador", () => {
    assert.equal(cuitValido("20123456786"), true);
    assert.equal(cuitValido("20123456787"), false);
    assert.equal(cuitValido("2012345678"), false);
  });

  test("condición estimada: monotributo, RI, exento, no alcanzado o nada", () => {
    assert.equal(
      condicionEstimada({ datosMonotributo: { categoriaMonotributo: { idImpuesto: 20 } } }),
      6,
    );
    assert.equal(
      condicionEstimada({
        datosRegimenGeneral: { impuesto: [{ idImpuesto: 30, estadoImpuesto: "AC" }] },
      }),
      1,
    );
    assert.equal(condicionEstimada({ datosRegimenGeneral: { impuesto: { idImpuesto: 32 } } }), 4);
    assert.equal(
      condicionEstimada({ datosRegimenGeneral: { impuesto: [{ idImpuesto: 34 }] } }),
      15,
    );
    assert.equal(
      condicionEstimada({
        datosRegimenGeneral: { impuesto: [{ idImpuesto: 30, estadoImpuesto: "BD" }] },
      }),
      null,
    );
    assert.equal(condicionEstimada({}), null);
  });

  test("nombre y domicilio fiscal", () => {
    assert.deepEqual(
      datosDePadron({
        datosGenerales: {
          razonSocial: "TALLER SRL",
          domicilioFiscal: {
            direccion: "AV SIEMPRE VIVA 123",
            localidad: "CORDOBA",
            descripcionProvincia: "CORDOBA",
            codPostal: "5000",
          },
        },
        datosRegimenGeneral: { impuesto: [{ idImpuesto: 30 }] },
      }),
      {
        nombre: "TALLER SRL",
        domicilio: "AV SIEMPRE VIVA 123, CORDOBA, CORDOBA, CP 5000",
        condicion_iva_id: 1,
      },
    );
    assert.equal(
      datosDePadron({ datosGenerales: { apellido: "PEREZ", nombre: "JUAN" } }).nombre,
      "PEREZ JUAN",
    );
  });

  test("buscarEnPadron: inválido 400, no encontrado o falla 409", async () => {
    await assert.rejects(buscarEnPadron({}, "123"), { status: 400 });
    await assert.rejects(buscarEnPadron({ getTaxpayerDetails: async () => null }, "20123456786"), {
      status: 409,
    });
    await assert.rejects(
      buscarEnPadron(
        {
          getTaxpayerDetails: async () => {
            throw new Error("coe.notAuthorized");
          },
        },
        "20123456786",
      ),
      (e) => e.status === 409 && /a mano/.test(e.message),
    );
    const r = await buscarEnPadron(
      {
        getTaxpayerDetails: async () => ({
          datosGenerales: { razonSocial: "X" },
          datosMonotributo: { categoriaMonotributo: {} },
        }),
      },
      "20123456786",
    );
    assert.deepEqual(r, { nombre: "X", domicilio: null, condicion_iva_id: 6 });
  });
});

describe("emisor", () => {
  test("la cola serializa por clave y no se traba con un error", async () => {
    const enCola = crearCola();
    const orden = [];
    const espera = (ms) => new Promise((r) => setTimeout(r, ms));
    const a = enCola("x", async () => {
      await espera(30);
      orden.push("a");
      throw new Error("falla");
    });
    const b = enCola("x", async () => {
      orden.push("b");
      return 2;
    });
    const c = enCola("y", async () => {
      orden.push("c");
      return 3;
    });
    await assert.rejects(a);
    assert.equal(await b, 2);
    assert.equal(await c, 3);
    assert.deepEqual(orden, ["c", "a", "b"]);
  });

  test("fechas de ARCA", () => {
    assert.equal(aFechaArca("2026-12-09"), "20261209");
    assert.equal(deFechaArca("20261209"), "2026-12-09");
    assert.equal(deFechaArca(""), null);
    assert.equal(hoyArgentina(new Date("2026-12-10T02:00:00Z")), "2026-12-09");
  });

  const base = {
    tipo: "factura",
    cbte_tipo: 6,
    pto_vta: 3,
    doc_tipo: 99,
    doc_nro: 0,
    condicion_iva_id: 5,
    neto: 100,
    iva: 21,
    total: 121,
    fecha_serv_desde: "2026-12-01",
    fecha_serv_hasta: "2026-12-05",
  };

  test("payload: servicio (Concepto 2), IVA 21 %, condición IVA y CbtesAsoc en NC", () => {
    const c = armarComprobante(base, 13, "2026-12-09");
    assert.deepEqual(
      { ...c, Iva: c.Iva },
      {
        CantReg: 1,
        PtoVta: 3,
        CbteTipo: 6,
        Concepto: 2,
        DocTipo: 99,
        DocNro: 0,
        CbteDesde: 13,
        CbteHasta: 13,
        CbteFch: "20261209",
        ImpTotal: 121,
        ImpTotConc: 0,
        ImpNeto: 100,
        ImpOpEx: 0,
        ImpIVA: 21,
        ImpTrib: 0,
        FchServDesde: "20261201",
        FchServHasta: "20261205",
        FchVtoPago: "20261209",
        MonId: "PES",
        MonCotiz: 1,
        CondicionIVAReceptorId: 5,
        Iva: [{ Id: 5, BaseImp: 100, Importe: 21 }],
      },
    );
    assert.equal(validarComprobante(c), null);
    const nc = armarComprobante(
      {
        ...base,
        tipo: "nota_credito",
        cbte_tipo: 8,
        asociada: {
          cbte_tipo: 6,
          pto_vta: 3,
          numero: 12,
          cuit: "30712345675",
          fecha: "2026-12-08",
        },
      },
      2,
      "2026-12-09",
    );
    assert.deepEqual(nc.CbtesAsoc, [
      { Tipo: 6, PtoVta: 3, Nro: 12, Cuit: "30712345675", CbteFch: "20261208" },
    ]);
    assert.match(validarComprobante({ ...c, ImpIVA: 21.01 }), /total/);
    assert.match(validarComprobante({ ...c, CondicionIVAReceptorId: undefined }), /condición/);
  });

  test("coincide: documento, importe, fecha y CAE", () => {
    const e = { ...base, numero: 13, fecha: "2026-12-09" };
    const info = {
      docTipo: 99,
      docNro: 0,
      impTotal: 121,
      cbteFch: "20261209",
      cbteDesde: 13,
      codAutorizacion: "70000000000001",
    };
    assert.equal(coincide(info, e), true);
    assert.equal(coincide({ ...info, impTotal: 120 }, e), false);
    assert.equal(coincide({ ...info, docTipo: 96 }, e), false);
    assert.equal(coincide({ ...info, cbteFch: "20261208" }, e), false);
    assert.equal(coincide({ ...info, codAutorizacion: "" }, e), false);
  });
});

describe("configuración, mapeos y seguridad", () => {
  const ENV_OK = {
    SUPABASE_URL: "http://127.0.0.1:54321",
    SUPABASE_ANON_KEY: "a",
    FACTURACION_DB_URL: "postgresql://facturacion_app:clave@127.0.0.1:54322/postgres",
    LOCALAPPDATA: path.join(os.tmpdir(), "no-existe-vtv"),
  };

  test(".env: faltantes, defaults, ARCA_TIMEOUT_MS y avisos de las variables viejas", () => {
    assert.throws(() => leerConfig({}), /SUPABASE_URL, SUPABASE_ANON_KEY, FACTURACION_DB_URL/);
    assert.throws(() => leerConfig({}, { archivo: "C:\\x\\.env" }), /en el archivo C:\\x\\\.env/);
    const c = leerConfig(ENV_OK);
    assert.equal(c.puerto, 3000);
    assert.equal(c.timeoutArca, 90_000);
    assert.equal(c.dbCa, null);
    assert.deepEqual(c.avisos, []);
    assert.equal("serviceKey" in c, false);
    assert.equal(leerConfig({ ...ENV_OK, ARCA_TIMEOUT_MS: "5000" }).timeoutArca, 5000);
    assert.throws(() => leerConfig({ ...ENV_OK, ARCA_TIMEOUT_MS: "10" }), /ARCA_TIMEOUT_MS/);
    // Las viejas ya no se exigen: si siguen, se avisa que se borren.
    const viejas = leerConfig({
      ...ENV_OK,
      SUPABASE_SERVICE_ROLE_KEY: "s",
      FACTURADOR_EMAILS: "x",
    });
    assert.equal(viejas.avisos.length, 2);
    assert.match(viejas.avisos[0], /SUPABASE_SERVICE_ROLE_KEY ya no se usa.*Borrala/);
    assert.match(viejas.avisos[1], /FACTURADOR_EMAILS ya no se usa.*Usuarios/);
    assert.deepEqual(avisosDeVariablesViejas({ FACTURADOR_EMAILS: "" }).length, 1);
  });

  test("FACTURACION_DB_URL: solo el rol facturacion_app, con contraseña y cifrada fuera de esta PC", () => {
    assert.equal(validarUrlBd(ENV_OK.FACTURACION_DB_URL).local, true);
    assert.equal(
      validarUrlBd(
        "postgresql://facturacion_app.abcdef:clave@aws-0-sa-east-1.pooler.supabase.com:6543/postgres",
      ).local,
      false,
    );
    assert.throws(() => validarUrlBd("no es url"), /no es una dirección válida/);
    assert.throws(() => validarUrlBd("mysql://facturacion_app:c@h/db"), /postgresql:\/\//);
    for (const usuario of ["postgres", "service_role", "authenticated", "facturacion_appx"]) {
      assert.throws(
        () => validarUrlBd(`postgresql://${usuario}:c@127.0.0.1:54322/postgres`),
        /usuario facturacion_app/,
        usuario,
      );
    }
    assert.throws(
      () => validarUrlBd("postgresql://facturacion_app@127.0.0.1:54322/postgres"),
      /contraseña/,
    );
    assert.throws(
      () =>
        validarUrlBd(
          "postgresql://facturacion_app.ref:c@pooler.supabase.com:6543/postgres?sslmode=disable",
        ),
      /cifrada/,
    );
    // Los mensajes nunca muestran la contraseña.
    try {
      validarUrlBd("postgresql://postgres:SuperSecreta@127.0.0.1/postgres");
    } catch (error) {
      assert.doesNotMatch(error.message, /SuperSecreta/);
    }
  });

  test("FACTURACION_DB_CA: la ruta dada tiene que existir; sin ella, supabase-ca.crt de la carpeta privada", async () => {
    assert.throws(
      () => leerConfig({ ...ENV_OK, FACTURACION_DB_CA: path.join(os.tmpdir(), "no-existe.crt") }),
      /FACTURACION_DB_CA apunta a/,
    );
    const local = await fs.mkdtemp(path.join(os.tmpdir(), "localappdata-"));
    try {
      const base = dirBase({ LOCALAPPDATA: local });
      await fs.mkdir(base, { recursive: true });
      await fs.writeFile(path.join(base, "supabase-ca.crt"), "CA");
      const c = leerConfig({ ...ENV_OK, LOCALAPPDATA: local });
      assert.equal(c.dbCa, path.join(base, "supabase-ca.crt"));
    } finally {
      await fs.rm(local, { recursive: true, force: true });
    }
  });

  test("conexión a Postgres: sin SSL en esta PC; en la nube SSL verificado, con el CA, ignorando sslmode", () => {
    const local = opcionesPool({ url: ENV_OK.FACTURACION_DB_URL });
    assert.equal(local.ssl, false);
    assert.equal(local.max, 4);
    assert.ok(local.connectionTimeoutMillis > 0 && local.query_timeout > 0);
    const nube = opcionesPool({
      url: "postgresql://facturacion_app.ref:c@pooler.supabase.com:6543/postgres?sslmode=no-verify&sslrootcert=x",
      ca: "ca.crt",
      leer: (r) => `contenido de ${r}`,
    });
    assert.deepEqual(nube.ssl, { rejectUnauthorized: true, ca: "contenido de ca.crt" });
    assert.doesNotMatch(nube.connectionString, /ssl/);
    assert.deepEqual(
      opcionesPool({ url: "postgresql://facturacion_app.ref:c@pooler.supabase.com:6543/postgres" })
        .ssl,
      { rejectUnauthorized: true },
    );
  });

  test("SQLSTATE → HTTP; conexión, contraseña y SSL con qué revisar", () => {
    assert.equal(errorDeRpc({ code: "22023", message: "m" }).status, 400);
    assert.equal(errorDeRpc({ code: "P0001", message: "m" }).status, 409);
    assert.equal(errorDeRpc({ code: "42501", message: "m" }).status, 403);
    assert.equal(
      errorDeRpc({ code: "42501", message: "Tu usuario no está habilitado" }).message,
      "Tu usuario no está habilitado",
    );
    const interno = errorDeRpc({ code: "XX000", message: "detalle interno" });
    assert.equal(interno.status, 500);
    assert.doesNotMatch(interno.message, /detalle interno/);
    assert.match(interno.detalleInterno, /detalle interno/);
    assert.equal(errorDeRpc({ code: "ECONNREFUSED", message: "x" }).message, MENSAJE_SIN_CONEXION);
    assert.equal(errorDeRpc({ code: "08006", message: "x" }).message, MENSAJE_SIN_CONEXION);
    assert.equal(errorDeRpc({ message: "Query read timeout" }).message, MENSAJE_SIN_CONEXION);
    assert.equal(
      errorDeRpc({ message: "Connection terminated due to connection timeout" }).message,
      MENSAJE_SIN_CONEXION,
    );
    assert.equal(errorDeRpc({ code: "28P01", message: "x" }).message, MENSAJE_BD_CREDENCIALES);
    assert.equal(
      errorDeRpc({
        code: "SELF_SIGNED_CERT_IN_CHAIN",
        message: "self-signed certificate in certificate chain",
      }).message,
      MENSAJE_BD_SSL,
    );
    // La contraseña de la URL no llega ni al log interno.
    assert.doesNotMatch(
      errorDeRpc({ code: "XX000", message: "postgresql://facturacion_app:Secreta@h/db" })
        .detalleInterno,
      /Secreta/,
    );
  });

  test("vencimiento del JWT (exp), o null si no se puede leer", () => {
    const carga = Buffer.from(JSON.stringify({ exp: 1_900_000_000, sub: "u" })).toString(
      "base64url",
    );
    assert.equal(vencimientoDe(`x.${carga}.y`), 1_900_000_000);
    assert.equal(vencimientoDe("no-es-un-jwt"), null);
    assert.equal(vencimientoDe(`x.${Buffer.from("{}").toString("base64url")}.y`), null);
  });

  test("Venta: factura.tipo = código y clase; NC aparte", () => {
    const v = venta({
      id: "5",
      precio: "121.00",
      factura_tipo: 6,
      factura_clase: "B",
      factura_pto_vta: 3,
      factura_numero: 12,
      factura_numero_texto: "00003-00000012",
      factura_cae: "70000000000001",
      nc_cae: null,
      usuario_id: "u",
      vendedor: "Ana",
    });
    assert.equal(v.factura.tipo, 6);
    assert.equal(v.factura.clase, "B");
    assert.equal(v.factura.numero_formateado, "00003-00000012");
    assert.equal(v.nc, null);
    assert.equal(v.vendedor_nombre, "Ana");
    assert.equal(v.empresa, null);
    assert.equal(v.cliente_transferencia, null);
  });

  test("Venta de una empresa: razón social, CUIT y su cliente de facturación (migración 72)", () => {
    const base = { id: "8", precio: "1000.00", medio: "transferencia" };
    const conCliente = venta({
      ...base,
      cliente_transferencia: "empresa",
      empresa_id: "3",
      empresa_razon_social: "Transportes del Sur SA",
      empresa_cuit: "30711111111",
      empresa_cliente_id: "12",
    });
    assert.equal(conCliente.cliente_transferencia, "empresa");
    assert.deepEqual(conCliente.empresa, {
      id: 3,
      razon_social: "Transportes del Sur SA",
      cuit: "30711111111",
      cliente_id: 12,
    });
    const sinCliente = venta({
      ...base,
      cliente_transferencia: "empresa",
      empresa_id: 3,
      empresa_razon_social: "X",
      empresa_cuit: "30711111111",
      empresa_cliente_id: null,
    });
    assert.equal(sinCliente.empresa.cliente_id, null);
    const consumidor = venta({
      ...base,
      cliente_transferencia: "consumidor_final",
      empresa_id: null,
    });
    assert.equal(consumidor.empresa, null);
    assert.equal(consumidor.cliente_transferencia, "consumidor_final");
  });

  test("Emision y detalle: numero_formateado, receptor, ítems con servicio_nombre, asociada", () => {
    const e = {
      id: 9,
      tipo: "nota_credito",
      clase: "B",
      cbte_tipo: 8,
      estado: "autorizada",
      pto_vta: 3,
      numero: 2,
      numero_texto: "00003-00000002",
      doc_tipo: 99,
      doc_nro: 0,
      condicion_iva_id: 5,
      condicion_iva: "Consumidor Final",
      receptor_domicilio: null,
      total: 121,
      neto: 100,
      iva: 21,
      venta_ids: [5],
      errores: [],
      observaciones: [],
      emisor: {
        cuit: "30712345675",
        razon_social: "Planta",
        domicilio: "Calle 1",
        iibb: "1",
        inicio_actividades: "2020-01-01",
        condicion_iva: "IVA Responsable Inscripto",
      },
      items: [
        { venta_id: 5, servicio: "VTV Auto", patente: "AA111AA", fecha: "2026-12-09", precio: 121 },
      ],
      asociada: {
        id: 8,
        cbte_tipo: 6,
        pto_vta: 3,
        numero: 12,
        numero_texto: "00003-00000012",
        fecha: "2026-12-08",
        cuit: "30712345675",
      },
      qr_url: "https://www.arca.gob.ar/fe/qr/?p=x",
    };
    const d = emisionDetalle(e, "data:image/png;base64,AAA");
    assert.equal(d.numero_formateado, "00003-00000002");
    assert.equal(d.items[0].servicio_nombre, "VTV Auto");
    assert.equal(d.asociada.numero_formateado, "00003-00000012");
    assert.equal(d.emisor.razon_social, "Planta");
    assert.equal(d.receptor.condicion_iva, "Consumidor Final");
    assert.equal(d.explicacion, null);
    const rechazada = emision({ ...e, estado: "rechazada", errores: [{ code: 10246, msg: "x" }] });
    assert.match(rechazada.explicacion, /Resolución General 5616/);
  });

  test("CSP: inline solo en estilos, imágenes data:/blob:, agente configurado", () => {
    // La BD solo acepta un agente de esta PC (migración 61): http://localhost|127.0.0.1:<puerto>.
    const csp = politicaSeguridad("http://127.0.0.1:9200");
    assert.match(csp, /style-src 'self' 'unsafe-inline'/);
    assert.match(csp, /img-src 'self' data: blob:/);
    assert.match(csp, /connect-src 'self' http:\/\/localhost:9100 http:\/\/127\.0\.0\.1:9200;/);
    assert.match(csp, /script-src 'self';/);
    // Sin agente o con el de siempre, una sola vez el por defecto.
    assert.match(politicaSeguridad(null), /connect-src 'self' http:\/\/localhost:9100;/);
    assert.match(
      politicaSeguridad("http://localhost:9100"),
      /connect-src 'self' http:\/\/localhost:9100;/,
    );
  });
});

describe("capturas del tutorial", () => {
  test("lista solo las NN-nombre.png que existen, ordenadas; sin carpeta, vacía", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "capturas-"));
    try {
      assert.deepEqual(await capturasDisponibles(dir), []);
      const carpeta = path.join(dir, "tutorial", "capturas");
      await fs.mkdir(carpeta, { recursive: true });
      for (const n of [
        "21-test-verificar.png",
        "01-requisitos.png",
        "LEEME.md",
        "x.png",
        "02-A.PNG",
      ])
        await fs.writeFile(path.join(carpeta, n), "x");
      assert.deepEqual(await capturasDisponibles(dir), [
        "01-requisitos.png",
        "21-test-verificar.png",
      ]);
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  });
});

describe(".env y carpeta privada fuera del proyecto", () => {
  test("rutas: %LOCALAPPDATA%\\FacturacionVTV (Windows) o ~/.facturacion-vtv; FACTURACION_ENV gana", () => {
    const env = { LOCALAPPDATA: "C:\\Users\\ana\\AppData\\Local" };
    assert.equal(dirBase(env, "win32"), "C:\\Users\\ana\\AppData\\Local\\FacturacionVTV");
    assert.equal(rutaEnv(env, "win32"), "C:\\Users\\ana\\AppData\\Local\\FacturacionVTV\\.env");
    assert.equal(
      dirCertsPorDefecto(env, "win32"),
      "C:\\Users\\ana\\AppData\\Local\\FacturacionVTV\\certs",
    );
    assert.equal(rutaEnv({}, "linux"), path.join(os.homedir(), ".facturacion-vtv", ".env"));
    assert.equal(
      dirCertsPorDefecto({}, "linux"),
      path.join(os.homedir(), ".facturacion-vtv", "certs"),
    );
    const propio = path.join(os.tmpdir(), "mi.env");
    assert.equal(rutaEnv({ ...env, FACTURACION_ENV: propio }, "win32"), path.resolve(propio));
  });

  test("lee el .env de afuera sin pisar lo del sistema; el del proyecto NO se lee y se avisa", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "env-"));
    try {
      const proyecto = path.join(dir, "Facturacion");
      await fs.mkdir(proyecto);
      const enProyecto = path.join(proyecto, ".env");
      await fs.writeFile(enProyecto, "SUPABASE_URL=del-proyecto\nOTRA=del-proyecto\n");
      const afuera = path.join(dir, "privada", ".env");
      await fs.mkdir(path.dirname(afuera));
      await fs.writeFile(afuera, "SUPABASE_URL=de-afuera\nPUERTO=4000\n");

      const env = { FACTURACION_ENV: afuera, PUERTO: "5000" };
      const r = cargarEnv({ env, envEnProyecto: enProyecto, dirProyecto: proyecto });
      assert.equal(r.cargado, true);
      assert.equal(r.ruta, afuera);
      assert.equal(env.SUPABASE_URL, "de-afuera");
      assert.equal(env.PUERTO, "5000", "lo del sistema gana");
      assert.equal(env.OTRA, undefined, "el .env del proyecto no se lee");
      assert.equal(r.avisos.length, 1);
      assert.match(r.avisos[0], /YA NO LO LEE/);
      assert.ok(r.avisos[0].includes(`move "${enProyecto}" "${afuera}"`));
      assert.match(r.avisos[0], /SUPABASE_SERVICE_ROLE_KEY y FACTURADOR_EMAILS/);

      // Sin .env afuera: no se carga nada (y se sigue avisando por el del proyecto).
      const vacio = {};
      const sin = cargarEnv({
        env: { ...vacio, FACTURACION_ENV: path.join(dir, "no-existe.env") },
        envEnProyecto: enProyecto,
        dirProyecto: proyecto,
      });
      assert.equal(sin.cargado, false);
      assert.equal(sin.avisos.length, 1);

      // FACTURACION_ENV apuntando adentro del proyecto: se lee (lo eligió) pero se avisa.
      await fs.rm(enProyecto);
      const adentro = path.join(proyecto, "config", ".env");
      await fs.mkdir(path.dirname(adentro));
      await fs.writeFile(adentro, "PUERTO=1\n");
      const r2 = cargarEnv({
        env: { FACTURACION_ENV: adentro },
        envEnProyecto: enProyecto,
        dirProyecto: proyecto,
      });
      assert.equal(r2.cargado, true);
      assert.match(r2.avisos[0], /dentro de la carpeta del proyecto/);
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  });

  test("npm run configurar: crea la carpeta y el .env con permisos solo del usuario; nunca pisa uno existente", async () => {
    const dir = await fs.mkdtemp(path.join(os.tmpdir(), "configurar-"));
    try {
      const ejemplo = path.join(dir, ".env.example");
      await fs.writeFile(
        ejemplo,
        "# comentario\nSUPABASE_URL=http://x\nSUPABASE_ANON_KEY=\nPUERTO=3000\n",
      );
      const ruta = path.join(dir, "FacturacionVTV", ".env");
      const llamadas = [];
      const icacls = async (args) => llamadas.push(args);
      const r = await prepararEnv({
        ruta,
        ejemplo,
        valores: { SUPABASE_ANON_KEY: "clave$1", FACTURACION_DB_URL: "postgresql://x" },
        plataforma: "win32",
        usuario: "ana",
        icacls,
      });
      assert.equal(r.creado, true);
      assert.deepEqual(llamadas, [
        [path.dirname(ruta), "/inheritance:r", "/grant:r", "ana:(OI)(CI)F"],
        [ruta, "/inheritance:r", "/grant:r", "ana:F"],
      ]);
      const texto = await fs.readFile(ruta, "utf8");
      assert.match(texto, /^SUPABASE_ANON_KEY=clave\$1$/m);
      assert.match(texto, /^FACTURACION_DB_URL=postgresql:\/\/x$/m);
      assert.match(texto, /^# comentario$/m);

      await fs.writeFile(ruta, "MIO=1\n");
      const otra = await prepararEnv({
        ruta,
        ejemplo,
        plataforma: "win32",
        usuario: "ana",
        icacls,
      });
      assert.equal(otra.creado, false);
      assert.equal(await fs.readFile(ruta, "utf8"), "MIO=1\n");
      assert.equal(llamadas.length, 2, "una carpeta o un .env que ya existen no se tocan");

      // Si icacls falla, se avisa cómo hacerlo a mano (y el archivo queda igual).
      const ruta2 = path.join(dir, "otra", ".env");
      const fallo = await prepararEnv({
        ruta: ruta2,
        ejemplo,
        plataforma: "win32",
        usuario: "ana",
        icacls: async () => {
          throw new Error("acceso denegado");
        },
      });
      assert.equal(fallo.creado, true);
      assert.equal(fallo.avisos.length, 2);
      assert.match(fallo.avisos[1], /icacls ".*\.env" \/inheritance:r \/grant:r "ana:F"/);
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  });

  test("completarEnv reemplaza la línea de la clave o la agrega al final", () => {
    assert.equal(completarEnv("A=1\nB=\n", { B: "2", C: "3" }), "A=1\nB=2\nC=3\n");
    assert.equal(completarEnv("# B=x\nB=\n", { B: "y" }), "# B=x\nB=y\n");
  });

  test("carpeta privada: en Windows icacls sin herencia solo al crearla", async () => {
    const dir = path.join(await fs.mkdtemp(path.join(os.tmpdir(), "privada-")), "nueva");
    const llamadas = [];
    const r = await prepararDirPrivado(dir, {
      plataforma: "win32",
      usuario: "ana",
      icacls: async (a) => llamadas.push(a),
    });
    assert.equal(r.creada, true);
    assert.deepEqual(llamadas, [[dir, "/inheritance:r", "/grant:r", "ana:(OI)(CI)F"]]);
    const otra = await prepararDirPrivado(dir, {
      plataforma: "win32",
      usuario: "ana",
      icacls: async (a) => llamadas.push(a),
    });
    assert.equal(otra.creada, false);
    assert.equal(llamadas.length, 1);
    await fs.rm(path.dirname(dir), { recursive: true, force: true });
  });
});

describe("RPC con el rol facturacion_app", () => {
  const FILAS_CATALOGO = [
    {
      nombre: "_facturacion_ventas",
      conjunto: true,
      clase_retorno: "p",
      tipo_retorno: "record",
      argumentos: ["p_estado", "p_desde", "p_venta_ids", "id", "precio"],
      modos: ["i", "i", "i", "t", "t"],
      tipos: ["text", "date", "bigint[]"],
    },
    {
      nombre: "_facturacion_guardar_config",
      conjunto: false,
      clase_retorno: "b",
      tipo_retorno: "jsonb",
      argumentos: ["p_datos", "p_usuario_id"],
      modos: null,
      tipos: ["jsonb", "uuid"],
    },
    {
      nombre: "_facturacion_guardar_cliente",
      conjunto: false,
      clase_retorno: "c",
      tipo_retorno: "facturacion_clientes",
      argumentos: ["p_id"],
      modos: null,
      tipos: ["bigint"],
    },
    {
      nombre: "_facturacion_exigir_admin",
      conjunto: false,
      clase_retorno: "p",
      tipo_retorno: "void",
      argumentos: ["p_usuario_id"],
      modos: null,
      tipos: ["uuid"],
    },
    {
      nombre: "_facturacion_config",
      conjunto: false,
      clase_retorno: "b",
      tipo_retorno: "jsonb",
      argumentos: null,
      modos: null,
      tipos: [],
    },
  ];

  /** Pool de mentira: la primera consulta es el catálogo; las demás responden con `responder`. */
  function poolFalso(responder) {
    const consultas = [];
    return {
      consultas,
      async query(sql, valores) {
        consultas.push({ sql, valores });
        if (/pg_catalog\.pg_proc/.test(sql)) return { rows: FILAS_CATALOGO };
        return responder(sql, valores);
      },
    };
  }

  test("firmas: argumentos de entrada con su tipo (sin las columnas de salida) y forma del retorno", () => {
    const f = firmasDe(FILAS_CATALOGO);
    assert.deepEqual(
      [...f.get("_facturacion_ventas").tipos],
      [
        ["p_estado", "text"],
        ["p_desde", "date"],
        ["p_venta_ids", "bigint[]"],
      ],
    );
    assert.equal(f.get("_facturacion_ventas").retorno, "filas");
    assert.equal(f.get("_facturacion_guardar_config").retorno, "valor");
    assert.equal(f.get("_facturacion_guardar_cliente").retorno, "fila");
    assert.equal(f.get("_facturacion_exigir_admin").retorno, "nada");
    assert.equal(f.get("_facturacion_config").tipos.size, 0);
    assert.equal(
      firmasDe([...FILAS_CATALOGO, FILAS_CATALOGO[0]]).get("_facturacion_ventas").ambigua,
      true,
    );
  });

  test("SQL calificado, argumentos con nombre y tipo, JSON como texto; los undefined no viajan", () => {
    const f = firmasDe(FILAS_CATALOGO);
    const filas = sqlDeLlamada("_facturacion_ventas", f.get("_facturacion_ventas"), {
      p_estado: "sin_facturar",
      p_desde: undefined,
      p_venta_ids: [1, 2],
    });
    assert.equal(
      filas.sql,
      "select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) as r from public._facturacion_ventas(p_estado => $1::text, p_venta_ids => $2::bigint[]) with ordinality as t",
    );
    assert.deepEqual(filas.valores, ["sin_facturar", [1, 2]]);
    const valor = sqlDeLlamada(
      "_facturacion_guardar_config",
      f.get("_facturacion_guardar_config"),
      {
        p_datos: { logo: null, lista: [1] },
        p_usuario_id: "u",
      },
    );
    assert.equal(
      valor.sql,
      "select to_jsonb(public._facturacion_guardar_config(p_datos => $1::jsonb, p_usuario_id => $2::uuid)) as r",
    );
    assert.deepEqual(valor.valores, ['{"logo":null,"lista":[1]}', "u"]);
    assert.equal(
      sqlDeLlamada("_facturacion_guardar_config", f.get("_facturacion_guardar_config"), {
        p_datos: null,
      }).valores[0],
      null,
    );
    assert.throws(
      () => sqlDeLlamada("_facturacion_config", f.get("_facturacion_config"), { p_x: 1 }),
      /no tiene el argumento p_x/,
    );
    assert.throws(
      () =>
        sqlDeLlamada("_facturacion_ventas", f.get("_facturacion_ventas"), {
          "p_estado => 1); drop table x; --": 1,
        }),
      /no tiene el argumento/,
    );
  });

  test("candado: solo _facturacion_* (sin tocar la base); lo que no está en el catálogo, 500", async () => {
    const pool = poolFalso(() => ({ rows: [] }));
    const rpc = crearRpc(pool);
    for (const nombre of [
      "registrar_venta",
      "_facturacionx",
      "public._facturacion_config",
      "_facturacion_X;drop",
    ]) {
      await assert.rejects(rpc(nombre), /RPC no permitida/, nombre);
    }
    assert.equal(pool.consultas.length, 0);
    await assert.rejects(rpc("_facturacion_inventada"), (e) => e.status === 500);
  });

  test("devuelve lo mismo que PostgREST y traduce los errores de Postgres", async () => {
    let siguiente;
    const pool = poolFalso(() => siguiente());
    const rpc = crearRpc(pool);
    siguiente = () => ({ rows: [{ r: [{ id: 1 }, { id: 2 }] }] });
    assert.deepEqual(await rpc("_facturacion_ventas", { p_estado: "sin_facturar" }), [
      { id: 1 },
      { id: 2 },
    ]);
    siguiente = () => ({ rows: [{ r: { cuit: "1" } }] });
    assert.deepEqual(await rpc("_facturacion_config"), { cuit: "1" });
    siguiente = () => ({ rows: [{ r: { id: 5 } }] });
    assert.deepEqual(await rpc("_facturacion_guardar_cliente", { p_id: 5 }), { id: 5 });
    siguiente = () => ({ rows: [{ _facturacion_exigir_admin: "" }] });
    assert.equal(await rpc("_facturacion_exigir_admin", { p_usuario_id: "u" }), null);
    assert.equal(
      pool.consultas.filter((c) => /pg_catalog/.test(c.sql)).length,
      1,
      "el catálogo se lee una sola vez",
    );

    siguiente = () => {
      const e = new Error("Solo un administrador puede cambiar la configuración de facturación");
      e.code = "42501";
      throw e;
    };
    await assert.rejects(rpc("_facturacion_exigir_admin", { p_usuario_id: "u" }), (e) => {
      assert.equal(e.status, 403);
      assert.match(e.message, /Solo un administrador/);
      return true;
    });
    siguiente = () => {
      const e = new Error("connect ECONNREFUSED 127.0.0.1:54322");
      e.code = "ECONNREFUSED";
      throw e;
    };
    await assert.rejects(rpc("_facturacion_config"), (e) => {
      assert.equal(e.status, 500);
      assert.equal(e.message, MENSAJE_SIN_CONEXION);
      return true;
    });
    // Una función que desapareció (42883): se vuelve a leer el catálogo la próxima vez.
    siguiente = () => {
      const e = new Error("function does not exist");
      e.code = "42883";
      throw e;
    };
    await assert.rejects(rpc("_facturacion_config"), (e) => e.status === 500);
    siguiente = () => ({ rows: [{ r: {} }] });
    await rpc("_facturacion_config");
    assert.equal(pool.consultas.filter((c) => /pg_catalog/.test(c.sql)).length, 2);
  });
});
