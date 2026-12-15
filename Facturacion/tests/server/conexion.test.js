// Unitarios de "Conectar con ARCA" (server/arca/conexion.js): sin red, sin base y con ARCA falso.
import { test, describe } from "node:test";
import assert from "node:assert/strict";
import { avisoCondicionEmisor, probarConexion, puntoDeVenta } from "../../server/arca/conexion.js";
import { crearArcaFalso } from "./_arca-falso.js";

const CUIT = "20123456786";

const responsableInscripto = {
  datosGenerales: {
    razonSocial: "PLANTA VTV SA",
    domicilioFiscal: {
      direccion: "RUTA 9 KM 1",
      localidad: "SALTA",
      descripcionProvincia: "SALTA",
    },
  },
  datosRegimenGeneral: { impuesto: [{ idImpuesto: 30, estadoImpuesto: "AC" }] },
};

describe("conectar con ARCA", () => {
  test("puntos de venta: habilitado, bloqueado y dado de baja", () => {
    assert.deepEqual(
      puntoDeVenta({ nro: 3, emisionTipo: "CAE - RECE", bloqueado: "N", fechaBaja: "NULL" }),
      {
        nro: 3,
        tipo: "CAE - RECE",
        habilitado: true,
        motivo: null,
      },
    );
    assert.equal(puntoDeVenta({ nro: 4, bloqueado: "S" }).motivo, "Bloqueado en ARCA");
    const baja = puntoDeVenta({ nro: 5, bloqueado: "N", fechaBaja: "20250101" });
    assert.equal(baja.habilitado, false);
    assert.match(baja.motivo, /baja \(20250101\)/);
  });

  test("aviso de condición: solo el Responsable Inscripto emite A y B", () => {
    assert.equal(avisoCondicionEmisor(1), null);
    assert.equal(avisoCondicionEmisor(null), null);
    assert.match(avisoCondicionEmisor(6), /Responsable Monotributo.*Factura C/s);
    assert.match(avisoCondicionEmisor(4), /IVA Sujeto Exento/);
  });

  test("conectado en homologación: sin puntos listados propone el 1 y trae los datos del padrón", async () => {
    const arca = crearArcaFalso();
    arca.padron.set(CUIT, responsableInscripto);
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" });
    assert.equal(r.autenticacion.ok, true);
    assert.deepEqual(r.puntos_venta, []);
    assert.equal(r.punto_sugerido, 1);
    assert.match(r.aviso_puntos, /homologación/);
    assert.deepEqual(r.emisor, {
      razon_social: "PLANTA VTV SA",
      domicilio: "RUTA 9 KM 1, SALTA, SALTA",
      condicion_iva_id: 1,
      condicion_iva: "IVA Responsable Inscripto",
    });
    assert.equal(r.aviso_emisor, null);
    assert.deepEqual(arca.llamadas, ["getSalesPoints", `getTaxpayerDetails ${CUIT}`]);
  });

  test("producción: un solo punto habilitado se propone; sin puntos, explica cómo crearlo", async () => {
    const arca = crearArcaFalso();
    arca.puntosDeVenta = [
      { nro: 2, emisionTipo: "CAE - RECE", bloqueado: "S", fechaBaja: "NULL" },
      { nro: 7, emisionTipo: "CAE - RECE", bloqueado: "N", fechaBaja: "NULL" },
    ];
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "produccion" });
    assert.equal(r.punto_sugerido, 7);
    assert.equal(r.aviso_puntos, null);
    assert.equal(r.puntos_venta.length, 2);

    arca.puntosDeVenta = [];
    const sinPuntos = await probarConexion({ arca, cuit: CUIT, ambiente: "produccion" });
    assert.equal(sinPuntos.punto_sugerido, null);
    assert.match(sinPuntos.aviso_puntos, /Factura Electrónica - Web Services/);
  });

  test("ARCA no acepta el certificado: explica qué hacer y no consulta el padrón", async () => {
    const arca = crearArcaFalso();
    arca.fallaAutenticacion = "Computador no autorizado a acceder al servicio";
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" });
    assert.equal(r.autenticacion.ok, false);
    assert.match(r.autenticacion.solucion, /WSASS/);
    assert.equal(r.emisor, null);
    assert.deepEqual(arca.llamadas, ["getSalesPoints"]);
  });

  test("errores de wsfe en la respuesta también cortan (el 602 'sin resultados' no)", async () => {
    const arca = crearArcaFalso();
    arca.getSalesPoints = async () => ({ errors: { err: [{ code: 602, msg: "Sin Resultados" }] } });
    assert.equal(
      (await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" })).autenticacion.ok,
      true,
    );
    arca.getSalesPoints = async () => ({ errors: { err: [{ code: 600, msg: "No autorizado" }] } });
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" });
    assert.equal(r.autenticacion.ok, false);
    assert.match(r.autenticacion.detalle, /\(600\)/);
  });

  test("padrón sin autorizar: conecta igual y pide cargar los datos a mano", async () => {
    const arca = crearArcaFalso();
    arca.getTaxpayerDetails = async () => {
      throw new Error("coe.notAuthorized");
    };
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" });
    assert.equal(r.autenticacion.ok, true);
    assert.equal(r.emisor, null);
    assert.match(r.aviso_emisor, /Cargalos a mano.*ws_sr_constancia_inscripcion/s);
    assert.doesNotMatch(r.aviso_emisor, /cargá los datos a mano\)/);
  });

  test("monotributista: trae los datos con el aviso de Factura C", async () => {
    const arca = crearArcaFalso();
    arca.padron.set(CUIT, {
      datosGenerales: { apellido: "PEREZ", nombre: "JUAN" },
      datosMonotributo: { categoriaMonotributo: { idImpuesto: 20 } },
    });
    const r = await probarConexion({ arca, cuit: CUIT, ambiente: "homologacion" });
    assert.equal(r.emisor.razon_social, "PEREZ JUAN");
    assert.equal(r.emisor.condicion_iva_id, 6);
    assert.match(r.aviso_emisor, /Factura C/);
  });
});
