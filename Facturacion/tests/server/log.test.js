// Unitarios del log en vivo (server/registro-vivo.js): sin red, sin base y con ARCA falso.
import { test, describe } from "node:test";
import assert from "node:assert/strict";
import {
  MAXIMO_DETALLE,
  conRegistro,
  crearRegistroVivo,
  datosDelPedido,
  detalleSeguro,
  pedidoEnCurso,
  tieneErrores,
} from "../../server/registro-vivo.js";
import { crearArcaFalso } from "./_arca-falso.js";

const PEM = "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBg\n-----END PRIVATE KEY-----";

describe("log en vivo", () => {
  test("detalle seguro: tapa PEM, token y sign; corta lo muy largo y avisa", () => {
    const d = detalleSeguro({
      clave: PEM,
      token: "A".repeat(40),
      xml: "<token>secreto</token><sign>firma</sign>",
      ok: 1,
    });
    assert.doesNotMatch(d.texto, /MIIEvQIBADANBg|AAAAAAAAAAAAAAAAAAAA|secreto|firma/);
    assert.match(d.texto, /\[PEM oculto\]/);
    assert.equal(d.cortado, false);
    const largo = detalleSeguro({ texto: "x".repeat(MAXIMO_DETALLE + 10) });
    assert.equal(largo.cortado, true);
    assert.match(largo.texto, /\(cortado\)$/);
    assert.equal(detalleSeguro(undefined), null);
  });

  test("sin nadie mirando no se publica nada (no hay historial)", () => {
    const r = crearRegistroVivo();
    assert.equal(r.publicar({ tipo: "api", titulo: "x" }), null);
    const vistos = [];
    const dejar = r.suscribir((e) => vistos.push(e));
    r.publicar({ tipo: "api", titulo: "GET /api/estado" });
    dejar();
    r.publicar({ tipo: "api", titulo: "después" });
    assert.equal(vistos.length, 1);
    assert.equal(vistos[0].titulo, "GET /api/estado");
    assert.equal(vistos[0].nivel, "info");
    assert.ok(vistos[0].id && vistos[0].hora);
    assert.equal(r.oyentes(), 0);
  });

  test("un oyente roto no frena a los demás", () => {
    const r = crearRegistroVivo();
    const vistos = [];
    r.suscribir(() => {
      throw new Error("conexión cerrada");
    });
    r.suscribir((e) => vistos.push(e));
    r.publicar({ tipo: "servidor", titulo: "x" });
    assert.equal(vistos.length, 1);
  });

  test("cada llamada a ARCA: operación, lo mandado, lo devuelto, contexto y duración", async () => {
    const r = crearRegistroVivo();
    const vistos = [];
    r.suscribir((e) => vistos.push(e));
    const falso = crearArcaFalso();
    const arca = conRegistro(falso, r, {
      ambiente: "homologacion",
      cuit: 20123456786,
      origen: "Emisión #7",
      emisionId: 7,
      usuario: "Ana",
    });
    const u = await arca.getLastVoucher(3, 6);
    assert.equal(u.cbteNro, 0, "devuelve lo mismo que ARCA");
    const [e] = vistos;
    assert.equal(e.tipo, "arca");
    assert.equal(e.operacion, "getLastVoucher");
    assert.match(e.titulo, /FECompUltimoAutorizado/);
    assert.equal(e.ok, true);
    assert.equal(e.ambiente, "homologacion");
    assert.equal(e.cuit, "20123456786");
    assert.equal(e.emision_id, 7);
    assert.equal(e.usuario, "Ana");
    assert.deepEqual(JSON.parse(e.pedido.texto), [3, 6]);
    assert.equal(JSON.parse(e.respuesta.texto).cbteNro, 0);
    assert.ok(e.duracion_ms >= 0);
  });

  test("error de ARCA: se publica con el mensaje y se vuelve a tirar igual", async () => {
    const r = crearRegistroVivo();
    const vistos = [];
    r.suscribir((e) => vistos.push(e));
    const falso = crearArcaFalso();
    falso.fallaAutenticacion = "Computador no autorizado a acceder al servicio";
    const arca = conRegistro(falso, r, { ambiente: "produccion" });
    await assert.rejects(arca.getSalesPoints(), /Computador no autorizado/);
    assert.equal(vistos[0].nivel, "error");
    assert.equal(vistos[0].ok, false);
    assert.match(vistos[0].error, /Computador no autorizado/);
  });

  test("un rechazo de ARCA (Resultado R) es error aunque la llamada no falle; el 602 no", async () => {
    assert.equal(tieneErrores({ response: { FeCabResp: { Resultado: "R" } } }), true);
    assert.equal(tieneErrores({ errors: { err: [{ code: 10016, msg: "x" }] } }), true);
    assert.equal(tieneErrores({ errors: { err: [{ code: 602, msg: "Sin Resultados" }] } }), false);
    assert.equal(tieneErrores({ response: { FeCabResp: { Resultado: "A" } } }), false);
    assert.equal(tieneErrores(null), false);

    const r = crearRegistroVivo();
    const vistos = [];
    r.suscribir((e) => vistos.push(e));
    const falso = crearArcaFalso();
    falso.proximoCreate.push("rechazar");
    const arca = conRegistro(falso, r, {});
    await arca.createVoucher({
      PtoVta: 1,
      CbteTipo: 6,
      CbteDesde: 1,
      CbteHasta: 1,
      CbteFch: "20261210",
      ImpTotal: 121,
    });
    assert.equal(vistos[0].nivel, "error");
    assert.match(vistos[0].respuesta.texto, /10246/);
  });

  test("sin nadie mirando no arma el detalle (no gasta en serializar)", async () => {
    const r = crearRegistroVivo();
    const arca = conRegistro(crearArcaFalso(), r, {});
    assert.equal((await arca.getLastVoucher(1, 6)).cbteNro, 0);
  });

  test("quién y desde dónde salen del pedido en curso", async () => {
    assert.deepEqual(datosDelPedido(), { usuario: null, ruta: null });
    const req = {
      method: "POST",
      originalUrl: "/api/verificacion?x=1",
      usuario: { nombre: "Ana" },
    };
    await pedidoEnCurso.run(req, async () => {
      await Promise.resolve();
      assert.deepEqual(datosDelPedido(), { usuario: "Ana", ruta: "POST /api/verificacion" });
    });
    const r = crearRegistroVivo();
    const vistos = [];
    r.suscribir((e) => vistos.push(e));
    const arca = conRegistro(crearArcaFalso(), r, {});
    await pedidoEnCurso.run(req, () => arca.getServerStatus());
    assert.equal(vistos[0].usuario, "Ana");
    assert.equal(vistos[0].origen, "POST /api/verificacion");
  });
});
