import { test } from "node:test";
import assert from "node:assert/strict";
import {
  cuitValido,
  avisoCuit,
  formatearCuit,
  avisoDni,
  textoDocumento,
} from "../../public/lib/cuit.js";
import { claseParaCliente, motivoClaseNoPermitida } from "../../public/lib/iva.js";

test("CUIT válidos (con y sin guiones)", () => {
  for (const c of ["20-12345678-6", "20123456786", "30712345671", "27-28033514-8", "20409378472"]) {
    assert.equal(cuitValido(c), true, c);
  }
});

test("CUIT inválidos: dígito verificador, largo, prefijo", () => {
  for (const c of ["20123456787", "2012345678", "201234567861", "99123456786", "", null, "abc"]) {
    assert.equal(cuitValido(c), false, String(c));
  }
});

test("avisos del CUIT para el usuario", () => {
  assert.equal(avisoCuit(""), null);
  assert.equal(avisoCuit("20123456786"), null);
  assert.match(avisoCuit("2012345"), /11 números \(escribiste 7\)/);
  assert.match(avisoCuit("20123456787"), /no es válido/);
});

test("formato y documento", () => {
  assert.equal(formatearCuit("20123456786"), "20-12345678-6");
  assert.equal(formatearCuit("123"), "123");
  assert.equal(textoDocumento({ doc_tipo: 80, doc_nro: "20123456786" }), "CUIT 20-12345678-6");
  assert.equal(textoDocumento({ doc_tipo: 96, doc_nro: "30123456" }), "DNI 30123456");
  assert.equal(avisoDni("30123456"), null);
  assert.match(avisoDni("123"), /7 u 8/);
});

test("clase que corresponde: A solo con CUIT y condición 1, 6, 13 o 16", () => {
  assert.equal(claseParaCliente(null), "B");
  for (const cond of [1, 6, 13, 16])
    assert.equal(claseParaCliente({ doc_tipo: 80, condicion_iva_id: cond }), "A");
  for (const cond of [4, 5, 15])
    assert.equal(claseParaCliente({ doc_tipo: 80, condicion_iva_id: cond }), "B");
  assert.equal(claseParaCliente({ doc_tipo: 96, condicion_iva_id: 1 }), "B");
});

test("mensajes claros cuando la clase no corresponde", () => {
  assert.match(motivoClaseNoPermitida(null, "A"), /necesita un cliente con CUIT/);
  assert.match(motivoClaseNoPermitida({ doc_tipo: 96, condicion_iva_id: 5 }, "A"), /tiene DNI/);
  assert.match(
    motivoClaseNoPermitida({ doc_tipo: 80, condicion_iva_id: 4 }, "A"),
    /IVA Sujeto Exento/,
  );
  assert.match(
    motivoClaseNoPermitida({ doc_tipo: 80, condicion_iva_id: 1 }, "B"),
    /exige Factura A/,
  );
  assert.equal(motivoClaseNoPermitida({ doc_tipo: 80, condicion_iva_id: 6 }, "A"), null);
  assert.equal(motivoClaseNoPermitida(null, "B"), null);
});

test("cada estado de una emisión se explica en español simple", async () => {
  const { EXPLICACION_ESTADO, sePuedeReintentar } = await import("../../public/lib/emisiones.js");
  assert.match(
    EXPLICACION_ESTADO.a_confirmar,
    /ARCA no respondió.*Reintentar.*no se va a facturar dos veces/,
  );
  assert.match(EXPLICACION_ESTADO.rechazada, /rechazó.*Reintentar/);
  assert.match(EXPLICACION_ESTADO.preparada, /No se llegó a enviar/);
  assert.match(EXPLICACION_ESTADO.autorizada, /CAE/);
  for (const e of ["rechazada", "a_confirmar", "preparada"])
    assert.equal(sePuedeReintentar({ estado: e }), true);
  assert.equal(sePuedeReintentar({ estado: "autorizada" }), false);
});

test("errores de ARCA tal cual ({ code, msg })", async () => {
  const { lineasArca } = await import("../../public/lib/emisiones.js");
  assert.deepEqual(lineasArca([{ code: 10016, msg: "Fecha fuera de rango" }, "texto"]), [
    "10016: Fecha fuera de rango",
    "texto",
  ]);
  assert.deepEqual(lineasArca(null), []);
});
