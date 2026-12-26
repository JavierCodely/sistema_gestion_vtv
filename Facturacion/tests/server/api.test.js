import http from "node:http";
// Integración de la API completa contra el Supabase LOCAL del proyecto con un ARCA falso (nunca ARCA
// real). Requiere `npm run db:start` en la raíz (usuarios del seed admin@vtv.local / cajero@vtv.local).
// Los tests de este archivo comparten estado y corren en orden.
import { test, before, after, describe } from "node:test";
import assert from "node:assert/strict";
import { createClient } from "@supabase/supabase-js";
import forge from "node-forge";
import {
  adminUsuarios,
  clienteComo,
  levantarApp,
  reservarBaseLocal,
  rpcOk,
  sqlLocal,
  supabaseLocal,
  tokenDe,
  URL_BD_LOCAL,
} from "./_entorno.js";
import { cuitAlAzar, generarPar } from "./_certificados.js";
import { emitirFacturaPrueba } from "../../scripts/prueba-homologacion.js";
import { crearAccesoArca } from "../../server/arca/acceso.js";
import { separarEventos } from "../../public/lib/api.js";

const sb = supabaseLocal();
const sufijo = `${Date.now()}`.slice(-7);
const EMAIL_INACTIVO = `inactivo${sufijo}@facturacion.local`;
// Cajero habilitado para facturar (perfiles.puede_facturar, migración 62) y activo: factura y no
// configura (migración 61).
const EMAIL_FACTURADOR = `facturador${sufijo}@facturacion.local`;
const FRASE = "Las facturas tendrán validez fiscal";
const CUIT = cuitAlAzar();
const CUIT_RI = cuitAlAzar();
const PV = 1000 + Math.floor(Math.random() * 8000);

let entorno;
let pedir;
let falso;
let token;
let admin; // cliente de Supabase del admin (para crear ventas y anularlas con las RPC del sistema)
let turnoId;
let socioId;
let servicioId;
let configOriginal;
let usuarioInactivoId;
let usuarioFacturadorId;
let tokenAdmin; // access token del admin del seed (Edge Function admin-usuarios)
let scriptDeps;
let clienteRi; // cliente Responsable Inscripto (Factura A)
let liberarBase; // candado: una sola corrida por base local (ver reservarBaseLocal)

async function nuevaVenta() {
  const patente = `FA${String(Math.floor(Math.random() * 1e6)).padStart(6, "0")}`;
  const v = await rpcOk(admin, "registrar_venta", {
    p_turno_id: turnoId,
    p_servicio_id: servicioId,
    p_medio_pago: "efectivo",
    p_patente: patente,
  });
  return Number(v.id);
}

async function facturar(cuerpo) {
  return pedir("POST", "/api/facturas", { token, body: cuerpo });
}

before(async () => {
  liberarBase = reservarBaseLocal(sb);
  // Nada en curso de corridas anteriores (bloquearía el cambio de ambiente). Solo BD local.
  sqlLocal(
    `update facturacion_emisiones set estado = 'cancelada', numero = null, numero_registrado_en = null, fecha = null, enviando_desde = null,
       mensaje = 'Cancelada por los tests de Facturacion' where estado in ('preparada', 'enviando', 'a_confirmar')`,
  );
  configOriginal = sqlLocal(
    "select cuit, razon_social, domicilio, iibb, inicio_actividades, punto_venta, ambiente from facturacion_configuracion where id",
  )[0];
  sqlLocal("update facturacion_configuracion set ambiente = 'homologacion' where id");

  entorno = await levantarApp({ sb });
  ({ pedir, falso } = entorno);

  // Datos del sistema de ventas, con las RPC de siempre (como admin).
  admin = await clienteComo(sb, "admin@vtv.local", "admin1234");
  tokenAdmin = await tokenDe(admin);
  const { data: cat, error: e1 } = await admin
    .from("categorias_servicio")
    .insert({ nombre: `Fact ${sufijo}` })
    .select("id")
    .single();
  assert.ifError(e1);
  const { data: serv, error: e2 } = await admin
    .from("servicios")
    .insert({
      nombre: `VTV Fact ${sufijo}`,
      categoria_id: cat.id,
      precio: 12100,
      requiere_certificado: false,
    })
    .select("id")
    .single();
  assert.ifError(e2);
  servicioId = serv.id;
  const { data: caja, error: e3 } = await admin
    .from("cajas")
    .insert({ nombre: `Caja Fact ${sufijo}` })
    .select("id")
    .single();
  assert.ifError(e3);
  // El turno es de un socio (migración 74): el efectivo inicial sale de su efectivo.
  const { data: socio, error: e4 } = await admin
    .from("socios")
    .insert({ nombre: `Socio Fact ${sufijo}` })
    .select("id")
    .single();
  assert.ifError(e4);
  socioId = socio.id;
  await rpcOk(admin, "movimiento_fondos", {
    p_cuenta: "efectivo",
    p_tipo: "ingreso",
    p_monto: 100,
    p_nota: "Tests de Facturacion",
    p_socio_id: socio.id,
  });
  turnoId = Number(
    (
      await rpcOk(admin, "abrir_turno", {
        p_caja_id: caja.id,
        p_socio_id: socio.id,
        p_efectivo_inicial: 100,
      })
    ).id,
  );

  // Usuarios de prueba con la Edge Function admin-usuarios (como el admin en Usuarios). Uno
  // habilitado para facturar pero desactivado en el sistema de ventas, y un cajero habilitado.
  usuarioInactivoId = (
    await adminUsuarios(sb, tokenAdmin, {
      accion: "crear",
      nombre: "Inactivo",
      apellido: "Prueba",
      email: EMAIL_INACTIVO,
      password: "inactivo1234",
      rol: "cajero",
      puede_facturar: true,
    })
  ).id;
  // Desactivado solo en el sistema de ventas (perfiles), sin el bloqueo de Auth que pone
  // admin-usuarios: así tiene un token válido y se prueba que la app lo rechaza igual (la BD).
  sqlLocal(`update perfiles set activo = false where id = '${usuarioInactivoId}'`);
  usuarioFacturadorId = (
    await adminUsuarios(sb, tokenAdmin, {
      accion: "crear",
      nombre: "Facturador",
      apellido: "Prueba",
      email: EMAIL_FACTURADOR,
      password: "facturador1234",
      rol: "cajero",
      puede_facturar: true,
    })
  ).id;

  const r = await pedir("POST", "/api/sesion", {
    body: { email: "admin@vtv.local", password: "admin1234" },
  });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  token = r.body.access_token;
});

after(async () => {
  // Sin el candado no se toca nada: la base es de la otra corrida.
  if (!liberarBase) return;
  try {
    if (turnoId) {
      const esperado = await rpcOk(admin, "efectivo_en_caja_de_turno", { p_turno_id: turnoId });
      await rpcOk(admin, "cerrar_turno", {
        p_turno_id: turnoId,
        p_efectivo_contado: Number(esperado),
        // Las ventas de estos tests son en efectivo: no entró nada por QR/Móvil (migración 71).
        p_qr_contado: 0,
        p_observaciones: "Tests de Facturacion",
      });
    }
    // El socio de prueba queda desactivado: con dos socios activos, la apertura de caja de los E2E
    // ya no lo elige sola (un socio no se borra: tiene historia).
    if (socioId) {
      const { error } = await admin.from("socios").update({ activo: false }).eq("id", socioId);
      assert.ifError(error);
    }
    // Los usuarios de prueba se borran como postgres (solo local); si quedaron con registros que
    // los referencian, la FK lo impide y quedan (no afecta otras corridas: el email lleva sufijo).
    for (const id of [usuarioInactivoId, usuarioFacturadorId].filter(Boolean)) {
      try {
        sqlLocal(`delete from auth.users where id = '${id}'`);
      } catch {
        // Ver arriba.
      }
    }
    sqlLocal(
      `update facturacion_emisiones set estado = 'cancelada', numero = null, numero_registrado_en = null, fecha = null, enviando_desde = null
         where estado in ('preparada', 'enviando', 'a_confirmar')`,
    );
    // Se restaura solo lo que se llegó a leer (si no, se borraría la configuración).
    if (configOriginal) {
      const c = configOriginal;
      const lit = (v) => (v == null ? "null" : `'${String(v).replace(/'/g, "''")}'`);
      sqlLocal(
        `update facturacion_configuracion set cuit = ${lit(c.cuit)}, razon_social = ${lit(c.razon_social)},
           domicilio = ${lit(c.domicilio)}, iibb = ${lit(c.iibb)}, inicio_actividades = ${lit(c.inicio_actividades)},
           punto_venta = ${lit(c.punto_venta)}, ambiente = ${lit(c.ambiente ?? "homologacion")} where id`,
      );
    }
  } finally {
    await entorno?.cerrar();
    liberarBase();
  }
});

describe("seguridad", () => {
  test("salud sin sesión; todo lo demás exige token", async () => {
    assert.deepEqual((await pedir("GET", "/api/salud")).body, { ok: true });
    const sin = await pedir("GET", "/api/estado");
    assert.equal(sin.status, 401);
    assert.match(sin.body.error, /Iniciá sesión/);
    assert.equal((await pedir("GET", "/api/estado", { token: "no-es-un-token" })).status, 401);
    assert.equal((await pedir("GET", "/api/certificados/homologacion/clave.key")).status, 401);
    assert.equal((await pedir("POST", "/api/facturas", { body: { venta_ids: [1] } })).status, 401);
  });

  test("usuario no habilitado para facturar: 403 con el mensaje de la BD (el cajero existe y está activo)", async () => {
    const r = await pedir("POST", "/api/sesion", {
      body: { email: "cajero@vtv.local", password: "cajero1234" },
    });
    assert.equal(r.status, 403);
    assert.equal(
      r.body.error,
      "Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios",
    );
    assert.equal(r.body.access_token, undefined);
    const cajero = await clienteComo(sb, "cajero@vtv.local", "cajero1234");
    const { data } = await cajero.auth.getSession();
    assert.equal(
      (await pedir("GET", "/api/estado", { token: data.session.access_token })).status,
      403,
    );
  });

  test("habilitar y quitar el permiso de facturar rige en el próximo pedido (sin volver a entrar)", async () => {
    const ses = await pedir("POST", "/api/sesion", {
      body: { email: EMAIL_FACTURADOR, password: "facturador1234" },
    });
    assert.equal(ses.status, 200, JSON.stringify(ses.body));
    const t = ses.body.access_token;
    assert.equal((await pedir("GET", "/api/estado", { token: t })).status, 200);
    await adminUsuarios(sb, tokenAdmin, {
      accion: "actualizar",
      id: usuarioFacturadorId,
      puede_facturar: false,
    });
    try {
      const sin = await pedir("GET", "/api/estado", { token: t });
      assert.equal(sin.status, 403);
      assert.match(sin.body.error, /no está habilitado para facturar/);
      const login = await pedir("POST", "/api/sesion", {
        body: { email: EMAIL_FACTURADOR, password: "facturador1234" },
      });
      assert.equal(login.status, 403);
      assert.equal(login.body.access_token, undefined);
    } finally {
      await adminUsuarios(sb, tokenAdmin, {
        accion: "actualizar",
        id: usuarioFacturadorId,
        puede_facturar: true,
      });
    }
    assert.equal((await pedir("GET", "/api/estado", { token: t })).status, 200);
  });

  test("usuario desactivado: 403 aunque esté habilitado para facturar", async () => {
    const r = await pedir("POST", "/api/sesion", {
      body: { email: EMAIL_INACTIVO, password: "inactivo1234" },
    });
    assert.equal(r.status, 403);
    assert.match(r.body.error, /desactivado/);
    assert.equal(r.body.access_token, undefined);
    // Con un token válido de Supabase (sacado por fuera de la app) tampoco pasa: se revisa en cada pedido.
    const inactivo = await clienteComo(sb, EMAIL_INACTIVO, "inactivo1234");
    const { data } = await inactivo.auth.getSession();
    const conToken = await pedir("GET", "/api/ventas", { token: data.session.access_token });
    assert.equal(conToken.status, 403);
    assert.match(conToken.body.error, /desactivado/);
    assert.equal(
      (
        await pedir("POST", "/api/facturas", {
          token: data.session.access_token,
          body: { venta_ids: [1], clase: "B" },
        })
      ).status,
      403,
    );
  });

  test("contraseña mala: 401; datos faltantes: 400; JSON roto: 400; cuerpo > 1 MB: 400", async () => {
    assert.equal(
      (await pedir("POST", "/api/sesion", { body: { email: "admin@vtv.local", password: "mala" } }))
        .status,
      401,
    );
    assert.equal((await pedir("POST", "/api/sesion", { body: {} })).status, 400);
    assert.equal((await pedir("POST", "/api/sesion", { body: "{roto" })).status, 400);
    const grande = await pedir("PUT", "/api/tutorial", {
      token,
      body: { paso: 1, hechos: { x: "a".repeat(1_100_000) }, terminado: false },
    });
    assert.equal(grande.status, 400);
  });

  test("sesión: datos del usuario y renovación", async () => {
    const yo = await pedir("GET", "/api/sesion", { token });
    assert.equal(yo.body.usuario.email, "admin@vtv.local");
    const login = await pedir("POST", "/api/sesion", {
      body: { email: "admin@vtv.local", password: "admin1234" },
    });
    assert.ok(login.body.refresh_token && login.body.expira_en && login.body.usuario.nombre);
    const ren = await pedir("POST", "/api/sesion/renovar", {
      body: { refresh_token: login.body.refresh_token },
    });
    assert.equal(ren.status, 200);
    assert.ok(ren.body.access_token);
    assert.equal(
      (await pedir("POST", "/api/sesion/renovar", { body: { refresh_token: "x" } })).status,
      401,
    );
  });

  test("cabeceras de seguridad y estáticos (HEAD, 404 sin volver a index.html)", async () => {
    const raiz = await pedir("GET", "/");
    assert.equal(raiz.status, 200);
    assert.match(raiz.texto, /<html/i);
    const csp = raiz.headers.get("content-security-policy");
    assert.match(csp, /style-src 'self' 'unsafe-inline'/);
    assert.match(csp, /connect-src 'self' http:\/\/localhost:9100/);
    assert.equal(raiz.headers.get("x-content-type-options"), "nosniff");
    assert.equal(raiz.headers.get("x-powered-by"), null);
    assert.equal((await pedir("HEAD", "/index.html")).status, 200);
    // Cada archivo se revalida: tras actualizar la app no se mezclan módulos viejos con nuevos.
    assert.equal(raiz.headers.get("cache-control"), "no-cache");
    const modulo = await pedir("GET", "/app.js");
    assert.equal(modulo.headers.get("cache-control"), "no-cache");
    const modificado = modulo.headers.get("last-modified");
    assert.ok(modificado, "manda Last-Modified para revalidar");
    // Pedido crudo: el fetch de Node agrega cabeceras de caché propias y fuerza el 200.
    const igual = await new Promise((resolve, reject) => {
      http
        .get(`${entorno.url}/app.js`, { headers: { "If-Modified-Since": modificado } }, (res) => {
          res.resume();
          resolve(res.statusCode);
        })
        .on("error", reject);
    });
    assert.equal(igual, 304, "si no cambió, no lo vuelve a mandar");
    assert.equal((await pedir("HEAD", "/tutorial/capturas/99-no-existe.png")).status, 404);
    const indice = await pedir("GET", "/tutorial/capturas/indice.json");
    assert.equal(indice.status, 200);
    assert.ok(Array.isArray(indice.body), "el índice de capturas es una lista");
    assert.ok(indice.body.every((n) => /^\d{2}-[a-z0-9-]+\.png$/.test(n)));
    assert.equal((await pedir("GET", "/no-existe.js")).status, 404);
    const api = await pedir("GET", "/api/no-existe", { token });
    assert.equal(api.status, 404);
    assert.ok(api.body.error);
    assert.equal((await pedir("GET", "/api/salud")).headers.get("cache-control"), "no-store");
  });
});

describe("configuración y certificados", () => {
  test("estado inicial: homologación y lo que falta", async () => {
    const r = await pedir("GET", "/api/estado", { token });
    assert.equal(r.status, 200);
    assert.equal(r.body.ambiente, "homologacion");
    assert.ok(r.body.falta.includes("certificado"));
  });

  test("guardar la configuración del emisor (el ambiente no se cambia por acá)", async () => {
    const r = await pedir("PUT", "/api/configuracion", {
      token,
      body: {
        cuit: CUIT,
        razon_social: "Planta VTV de Prueba SA",
        domicilio: "Ruta 9 km 10",
        iibb: "901-123456",
        inicio_actividades: "2020-01-01",
        punto_venta: PV,
        papel_mm: 80,
        impresora_modo: "navegador",
        ambiente: "homologacion",
      },
    });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.cuit, CUIT);
    assert.equal(r.body.punto_venta, PV);
    assert.equal(r.body.completa, true);
    const malo = await pedir("PUT", "/api/configuracion", { token, body: { cuit: "20123456787" } });
    assert.equal(malo.status, 400);
    assert.match(malo.body.error, /CUIT/);
    assert.equal(
      (await pedir("PUT", "/api/configuracion", { token, body: { hackear: 1 } })).status,
      400,
    );
  });

  test("generar clave + CSR, descargar, subir certificado (par, CUIT, vencimiento)", async () => {
    const ultimaAuditoria = Number(
      sqlLocal("select coalesce(max(id), 0) as id from facturacion_auditoria")[0].id,
    );
    const gen = await pedir("POST", "/api/certificados/generar", {
      token,
      body: { ambiente: "homologacion", alias: "vtvhomo" },
    });
    assert.equal(gen.status, 200, JSON.stringify(gen.body));
    const csr = forge.pki.certificationRequestFromPem(gen.body.csr);
    assert.equal(csr.subject.getField({ type: "2.5.4.5" }).value, `CUIT ${CUIT}`);
    assert.equal(csr.subject.getField("O").value, "Planta VTV de Prueba SA");
    assert.equal(
      (
        await pedir("POST", "/api/certificados/generar", {
          token,
          body: { ambiente: "homologacion", alias: "con espacios" },
        })
      ).status,
      400,
    );

    const desc = await pedir("GET", "/api/certificados/homologacion/clave.key", { token });
    assert.equal(desc.status, 200);
    assert.match(desc.headers.get("content-disposition"), /attachment/);
    const claves = { privateKey: forge.pki.privateKeyFromPem(desc.texto) };
    claves.publicKey = forge.pki.setRsaPublicKey(claves.privateKey.n, claves.privateKey.e);

    // Certificado de otro par: no corresponde.
    const ajeno = generarPar({ cuit: CUIT });
    const mal = await pedir("POST", "/api/certificados/subir", {
      token,
      body: { ambiente: "homologacion", certificado: ajeno.certPem },
    });
    assert.equal(mal.status, 409);
    // De otro CUIT: 409.
    const otroCuit = generarPar({ cuit: cuitAlAzar(), claves });
    assert.equal(
      (
        await pedir("POST", "/api/certificados/subir", {
          token,
          body: { ambiente: "homologacion", certificado: otroCuit.certPem },
        })
      ).status,
      409,
    );
    // El de la clave generada: OK.
    const propio = generarPar({ cuit: CUIT, alias: "vtvhomo", claves });
    const ok = await pedir("POST", "/api/certificados/subir", {
      token,
      body: { ambiente: "homologacion", certificado: propio.certPem },
    });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.certificado, true);
    assert.equal(ok.body.cuit, CUIT);

    const estado = await pedir("GET", "/api/estado", { token });
    assert.deepEqual(estado.body.falta, []);
    assert.equal(estado.body.certificado.cargado, true);
    assert.equal(estado.body.configuracion_completa, true);

    // Auditoría: lo que salió bien, con quién y en qué ambiente (los intentos fallidos no).
    const auditoria = sqlLocal(
      `select a.accion, a.ambiente, p.email from facturacion_auditoria a join perfiles p on p.id = a.usuario_id
         where a.id > ${ultimaAuditoria} order by a.id`,
    );
    assert.deepEqual(
      auditoria.map((a) => `${a.accion} ${a.ambiente} ${a.email}`),
      [
        "generar_clave homologacion admin@vtv.local",
        "descargar_clave homologacion admin@vtv.local",
        "subir_certificado homologacion admin@vtv.local",
      ],
    );
  });

  test("un facturador que no es admin factura, pero no configura ni toca certificados", async () => {
    const ses = await pedir("POST", "/api/sesion", {
      body: { email: EMAIL_FACTURADOR, password: "facturador1234" },
    });
    assert.equal(ses.status, 200, JSON.stringify(ses.body));
    const t = ses.body.access_token;
    const antes = sqlLocal("select count(*)::int as n from facturacion_auditoria")[0].n;
    const config = sqlLocal(
      "select razon_social, ambiente from facturacion_configuracion where id",
    )[0];

    assert.equal((await pedir("GET", "/api/estado", { token: t })).status, 200);
    assert.equal((await pedir("GET", "/api/ventas?estado=sin_facturar", { token: t })).status, 200);
    const rechazos = [
      await pedir("PUT", "/api/configuracion", { token: t, body: { razon_social: "Otra SA" } }),
      await pedir("POST", "/api/configuracion/ambiente", {
        token: t,
        body: { ambiente: "produccion", confirmacion: FRASE },
      }),
      await pedir("POST", "/api/certificados/generar", {
        token: t,
        body: { ambiente: "homologacion", alias: "intruso" },
      }),
      await pedir("GET", "/api/certificados/homologacion/clave.key", { token: t }),
      await pedir("POST", "/api/certificados/subir", {
        token: t,
        body: { ambiente: "homologacion", certificado: generarPar({ cuit: CUIT }).certPem },
      }),
      await pedir("POST", "/api/conexion/probar", { token: t }),
    ];
    for (const r of rechazos) {
      assert.equal(r.status, 403, JSON.stringify(r.body));
      assert.match(r.body.error, /Solo un administrador/);
    }
    // Nada cambió: ni la configuración, ni el certificado, ni la auditoría.
    assert.deepEqual(
      sqlLocal("select razon_social, ambiente from facturacion_configuracion where id")[0],
      config,
    );
    assert.equal(sqlLocal("select count(*)::int as n from facturacion_auditoria")[0].n, antes);
    const estado = await pedir("GET", "/api/estado", { token });
    assert.equal(estado.body.certificado.cargado, true);
    assert.deepEqual(estado.body.falta, []);
    // La descarga del CSR (no es secreto) sigue abierta.
    assert.equal(
      (await pedir("GET", "/api/certificados/homologacion/pedido.csr", { token: t })).status,
      200,
    );
  });

  test("ninguna respuesta trae claves, certificados ni la contraseña de la base", async () => {
    const clave = new URL(URL_BD_LOCAL).password;
    for (const ruta of ["/api/estado", "/api/configuracion", "/api/certificados", "/api/sesion"]) {
      const r = await pedir("GET", ruta, { token });
      assert.equal(r.status, 200);
      assert.doesNotMatch(r.texto, /PRIVATE KEY|BEGIN CERTIFICATE/);
      assert.ok(!r.texto.includes(clave), `${ruta} trae la contraseña de la base`);
    }
    const certs = await pedir("GET", "/api/certificados", { token });
    assert.deepEqual(Object.keys(certs.body).sort(), ["homologacion", "produccion"]);
    assert.ok(!entorno.logs.some((l) => /PRIVATE KEY|BEGIN CERTIFICATE/.test(l)));
  });

  test("verificar todo: certificado, vencimiento, ARCA, WSAA, punto de venta y Supabase", async () => {
    const r = await pedir("POST", "/api/verificacion", { token });
    assert.equal(r.status, 200);
    const porId = Object.fromEntries(r.body.chequeos.map((c) => [c.id, c]));
    for (const id of [
      "certificado",
      "vencimiento",
      "servidor",
      "wsaa",
      "punto_venta",
      "supabase",
    ]) {
      assert.equal(porId[id]?.ok, true, `${id}: ${porId[id]?.detalle}`);
    }
    falso.fallaAutenticacion = "Computador no autorizado a acceder al servicio";
    const mal = await pedir("POST", "/api/verificacion", { token });
    falso.fallaAutenticacion = null;
    const wsaa = mal.body.chequeos.find((c) => c.id === "wsaa");
    assert.equal(wsaa.ok, false);
    assert.match(wsaa.solucion, /WSASS|relaci/i);
  });

  test("conectar con ARCA: prueba el ingreso, propone los datos del padrón y los puntos de venta", async () => {
    falso.padron.set(CUIT, {
      datosGenerales: {
        razonSocial: "PLANTA DE PRUEBA SA",
        domicilioFiscal: { direccion: "RUTA 9 KM 1", localidad: "SALTA" },
      },
      datosRegimenGeneral: { impuesto: [{ idImpuesto: 30, estadoImpuesto: "AC" }] },
    });
    falso.puntosDeVenta = [
      { nro: PV, emisionTipo: "CAE - RECE", bloqueado: "N", fechaBaja: "NULL" },
    ];
    const llamadasAntes = falso.llamadas.length;
    const r = await pedir("POST", "/api/conexion/probar", { token });
    falso.puntosDeVenta = [];
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.ambiente, "homologacion");
    assert.equal(r.body.autenticacion.ok, true);
    assert.equal(r.body.punto_sugerido, PV);
    assert.deepEqual(r.body.emisor, {
      razon_social: "PLANTA DE PRUEBA SA",
      domicilio: "RUTA 9 KM 1, SALTA",
      condicion_iva_id: 1,
      condicion_iva: "IVA Responsable Inscripto",
    });
    // Solo lee: no factura ni toca la configuración.
    assert.deepEqual(falso.llamadas.slice(llamadasAntes), [
      "getSalesPoints",
      `getTaxpayerDetails ${CUIT}`,
    ]);

    falso.fallaAutenticacion = "Computador no autorizado a acceder al servicio";
    const mal = await pedir("POST", "/api/conexion/probar", { token });
    falso.fallaAutenticacion = null;
    assert.equal(mal.status, 200);
    assert.equal(mal.body.autenticacion.ok, false);
    assert.match(mal.body.autenticacion.solucion, /WSASS|relaci/i);
    assert.equal(mal.body.emisor, null);
  });

  test("log en vivo: un admin ve cada llamada a ARCA y cada pedido a la API; nada se guarda", async () => {
    // Un facturador que no es admin no lo puede abrir.
    const ses = await pedir("POST", "/api/sesion", {
      body: { email: EMAIL_FACTURADOR, password: "facturador1234" },
    });
    assert.equal(ses.body.usuario.rol, "cajero");
    const prohibido = await pedir("GET", "/api/log/vivo", { token: ses.body.access_token });
    assert.equal(prohibido.status, 403);
    assert.equal((await pedir("GET", "/api/log/vivo")).status, 401);

    // Lo de ANTES de abrir el log no aparece (no hay historial).
    await pedir("POST", "/api/verificacion", { token });

    const control = new AbortController();
    const r = await fetch(`${entorno.url}/api/log/vivo`, {
      headers: { Authorization: `Bearer ${token}` },
      signal: control.signal,
    });
    assert.equal(r.status, 200);
    assert.match(r.headers.get("content-type"), /text\/event-stream/);
    const eventos = [];
    let crudo = "";
    const lector = r.body.getReader();
    const decodificador = new TextDecoder();
    async function leerHasta(condicion) {
      const fin = Date.now() + 10_000;
      while (!condicion()) {
        if (Date.now() > fin)
          throw new Error(`No llegó el evento esperado: ${JSON.stringify(eventos)}`);
        const { value, done } = await lector.read();
        if (done) break;
        const texto = decodificador.decode(value, { stream: true });
        crudo += texto;
        const { eventos: nuevos, resto } = separarEventos(crudo);
        crudo = resto;
        eventos.push(...nuevos);
      }
    }
    try {
      await leerHasta(() => eventos.some((e) => e.tipo === "inicio"));
      assert.equal(eventos.filter((e) => e.tipo !== "inicio").length, 0, "sin historial");

      falso.fallaAutenticacion = "Computador no autorizado a acceder al servicio";
      await pedir("POST", "/api/verificacion", { token });
      falso.fallaAutenticacion = null;
      await leerHasta(() =>
        eventos.some((e) => e.tipo === "api" && e.ruta === "POST /api/verificacion"),
      );
      const arca = eventos.filter((e) => e.tipo === "arca");
      const puntos = arca.find((e) => e.operacion === "getSalesPoints");
      assert.ok(puntos, "se ve la llamada a ARCA");
      assert.equal(puntos.nivel, "error");
      assert.match(puntos.error, /Computador no autorizado/);
      assert.equal(puntos.ambiente, "homologacion");
      assert.equal(puntos.origen, "Verificar todo");
      assert.ok(puntos.usuario, "con quién la hizo");
      const api = eventos.find((e) => e.tipo === "api" && e.ruta === "POST /api/verificacion");
      assert.equal(api.status, 200);

      // Un error de la API (409) llega con su mensaje.
      await pedir("POST", "/api/facturas", {
        token,
        body: { venta_ids: [999999999], cliente_id: null, clase: "B", agrupar: true },
      });
      await leerHasta(() => eventos.some((e) => e.tipo === "api" && e.status >= 400));
      const fallo = eventos.find((e) => e.tipo === "api" && e.status >= 400);
      assert.equal(fallo.nivel, "error");
      assert.ok(fallo.mensaje, "trae el mensaje de error");
      assert.doesNotMatch(JSON.stringify(eventos), /PRIVATE KEY|BEGIN CERTIFICATE/);
    } finally {
      control.abort();
    }
  });

  test("tutorial: progreso con datos libres", async () => {
    const hechos = {
      "csr-app": [true, false],
      _datos: { cuit: CUIT, razon_social: "X", alias: "vtvhomo", alias_produccion: "vtvprod" },
    };
    const put = await pedir("PUT", "/api/tutorial", {
      token,
      body: { paso: 7, hechos, terminado: false },
    });
    assert.equal(put.status, 200, JSON.stringify(put.body));
    const get = await pedir("GET", "/api/tutorial", { token });
    assert.equal(get.body.paso, 7);
    assert.deepEqual(get.body.hechos, hechos);
    assert.equal(
      (await pedir("PUT", "/api/tutorial", { token, body: { paso: "x", hechos: {} } })).status,
      400,
    );
  });

  test("tabla de errores comunes", async () => {
    const r = await pedir("GET", "/api/errores-arca", { token });
    assert.ok(r.body.some((e) => e.codigo === "10246"));
  });
});

describe("clientes y padrón", () => {
  test("alta, edición, búsqueda y validación del CUIT", async () => {
    const alta = await pedir("POST", "/api/clientes", {
      token,
      body: {
        nombre: `Taller ${sufijo} SRL`,
        doc_tipo: 80,
        doc_nro: CUIT_RI,
        condicion_iva_id: 1,
        domicilio: "Calle 1",
        email: "taller@ejemplo.com",
      },
    });
    assert.equal(alta.status, 201, JSON.stringify(alta.body));
    clienteRi = alta.body;
    assert.equal(clienteRi.condicion_iva, "IVA Responsable Inscripto");
    const edit = await pedir("PUT", `/api/clientes/${clienteRi.id}`, {
      token,
      body: { domicilio: "Calle 2" },
    });
    assert.equal(edit.body.domicilio, "Calle 2");
    const busca = await pedir(
      "GET",
      `/api/clientes?buscar=${encodeURIComponent(`Taller ${sufijo}`)}`,
      { token },
    );
    assert.equal(busca.body.clientes[0].id, clienteRi.id);
    const malo = await pedir("POST", "/api/clientes", {
      token,
      body: { nombre: "X", doc_tipo: 80, doc_nro: "20123456787", condicion_iva_id: 1 },
    });
    assert.equal(malo.status, 400);
    const dniRi = await pedir("POST", "/api/clientes", {
      token,
      body: { nombre: "X", doc_tipo: 96, doc_nro: 30123456, condicion_iva_id: 1 },
    });
    assert.equal(dniRi.status, 400);
  });

  test("Buscar en ARCA completa nombre, domicilio y condición; si falla, 409", async () => {
    falso.padron.set("20123456786", {
      datosGenerales: {
        razonSocial: "PEREZ JUAN",
        domicilioFiscal: {
          direccion: "MITRE 100",
          localidad: "SALTA",
          descripcionProvincia: "SALTA",
        },
      },
      datosMonotributo: { categoriaMonotributo: { idImpuesto: 20 } },
    });
    const r = await pedir("GET", "/api/padron/20-12345678-6", { token });
    assert.deepEqual(r.body, {
      nombre: "PEREZ JUAN",
      domicilio: "MITRE 100, SALTA, SALTA",
      condicion_iva_id: 6,
    });
    assert.equal((await pedir("GET", "/api/padron/20111111112", { token })).status, 409);
    assert.equal((await pedir("GET", "/api/padron/123", { token })).status, 400);
  });

  test("Factura A al Responsable Inscripto; Factura B a un RI se rechaza", async () => {
    const v = await nuevaVenta();
    const b = await facturar({
      venta_ids: [v],
      cliente_id: clienteRi.id,
      clase: "B",
      agrupar: false,
    });
    assert.equal(b.status, 409);
    assert.match(b.body.error, /Factura A/);
    const a = await facturar({
      venta_ids: [v],
      cliente_id: clienteRi.id,
      clase: "A",
      agrupar: false,
    });
    assert.equal(a.status, 200, JSON.stringify(a.body));
    const e = a.body.emisiones[0];
    assert.equal(e.estado, "autorizada");
    assert.equal(e.cbte_tipo, 1);
    assert.equal(e.clase, "A");
    assert.equal(e.receptor.doc_tipo, 80);
    const pedido = falso.pedidos.at(-1);
    assert.equal(pedido.DocNro, Number(CUIT_RI));
    assert.equal(pedido.CondicionIVAReceptorId, 1);
    assert.equal(pedido.ImpNeto + pedido.ImpIVA, pedido.ImpTotal);
  });
});

describe("facturación con ARCA falso", () => {
  test("Factura B a consumidor final: CAE, venta facturada y ticket con QR", async () => {
    const v = await nuevaVenta();
    const sin = await pedir("GET", "/api/ventas?estado=sin_facturar", { token });
    assert.ok(sin.body.ventas.some((x) => x.id === v));
    const total = await pedir("POST", "/api/ventas/total", { token, body: { venta_ids: [v] } });
    assert.deepEqual(total.body, {
      cantidad: 1,
      total: 12100,
      neto: 10000,
      iva: 2100,
      no_facturables: [],
    });

    const r = await facturar({ venta_ids: [v], cliente_id: null, clase: "B", agrupar: false });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    const e = r.body.emisiones[0];
    assert.equal(e.estado, "autorizada");
    assert.match(e.cae, /^\d{14}$/);
    assert.equal(e.cbte_tipo, 6);
    assert.equal(
      e.numero_formateado,
      `${String(PV).padStart(5, "0")}-${String(e.numero).padStart(8, "0")}`,
    );
    assert.deepEqual([e.total, e.neto, e.iva], [12100, 10000, 2100]);
    assert.equal(e.explicacion, null);

    const pedido = falso.pedidos.at(-1);
    assert.equal(pedido.Concepto, 2);
    assert.equal(pedido.DocTipo, 99);
    assert.equal(pedido.DocNro, 0);
    assert.equal(pedido.CondicionIVAReceptorId, 5);
    assert.deepEqual(pedido.Iva, [{ Id: 5, BaseImp: 10000, Importe: 2100 }]);
    assert.ok(pedido.FchServDesde && pedido.FchServHasta && pedido.FchVtoPago);

    const facturadas = await pedir("GET", "/api/ventas?estado=facturadas", { token });
    const venta = facturadas.body.ventas.find((x) => x.id === v);
    assert.equal(venta.factura.tipo, 6);
    assert.equal(venta.factura.clase, "B");
    assert.equal(venta.factura.cae, e.cae);
    assert.equal(venta.factura.emision_id, e.id);

    const det = await pedir("GET", `/api/emisiones/${e.id}`, { token });
    assert.match(det.body.qr_url, /^https:\/\/www\.arca\.gob\.ar\/fe\/qr\/\?p=/);
    assert.match(det.body.qr_imagen, /^data:image\/png;base64,/);
    assert.equal(det.body.items[0].servicio_nombre, `VTV Fact ${sufijo}`);
    assert.equal(det.body.emisor.razon_social, "Planta VTV de Prueba SA");
    assert.equal(det.body.emisor.cuit, CUIT);
    const qr = JSON.parse(Buffer.from(det.body.qr_url.split("?p=")[1], "base64").toString("utf8"));
    assert.equal(qr.codAut, Number(e.cae));

    // Facturar otra vez la misma venta: regla de la BD (409).
    const otra = await facturar({ venta_ids: [v], cliente_id: null, clase: "B", agrupar: false });
    assert.equal(otra.status, 409);
    assert.match(otra.body.error, /ya está facturada/);
  });

  test("agrupada: una sola factura con todas; una por venta: una cada una", async () => {
    const [v1, v2, v3, v4] = [
      await nuevaVenta(),
      await nuevaVenta(),
      await nuevaVenta(),
      await nuevaVenta(),
    ];
    const agr = await facturar({
      venta_ids: [v1, v2],
      cliente_id: null,
      clase: "B",
      agrupar: true,
    });
    assert.equal(agr.body.emisiones.length, 1);
    assert.deepEqual(agr.body.emisiones[0].venta_ids.sort(), [v1, v2].sort());
    assert.equal(agr.body.emisiones[0].total, 24200);
    const sep = await facturar({
      venta_ids: [v3, v4],
      cliente_id: null,
      clase: "B",
      agrupar: false,
    });
    assert.equal(sep.body.emisiones.length, 2);
    assert.ok(sep.body.emisiones.every((x) => x.estado === "autorizada" && x.total === 12100));
    assert.equal(sep.body.emisiones[1].numero, sep.body.emisiones[0].numero + 1);
    assert.equal((await facturar({ venta_ids: [], clase: "B" })).status, 400);

    // La agrupada: cada venta guarda el mismo comprobante y su parte; las partes suman la factura.
    const f = agr.body.emisiones[0];
    const facturadas = await pedir("GET", "/api/ventas?estado=facturadas", { token });
    const partes = facturadas.body.ventas.filter((x) => [v1, v2].includes(x.id));
    assert.equal(partes.length, 2);
    for (const p of partes) {
      assert.equal(p.factura.emision_id, f.id);
      assert.equal(p.factura.numero, f.numero);
      assert.equal(p.factura.cae, f.cae);
      assert.equal(Math.round((p.factura.neto + p.factura.iva) * 100), p.precio * 100);
    }
    const centavos = (campo) => partes.reduce((s, p) => s + Math.round(p.factura[campo] * 100), 0);
    assert.equal(centavos("neto"), Math.round(f.neto * 100));
    assert.equal(centavos("iva"), Math.round(f.iva * 100));
  });

  test("una por venta: se frena en la primera que no se autoriza y el resto queda sin facturar", async () => {
    const [v1, v2, v3] = [await nuevaVenta(), await nuevaVenta(), await nuevaVenta()];
    const antes = falso.ultimo(PV, 6);
    const pedidos = falso.pedidos.length;
    falso.proximoCreate.push("aprobar", "rechazar");
    const r = await facturar({
      venta_ids: [v1, v2, v3],
      cliente_id: null,
      clase: "B",
      agrupar: false,
    });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.deepEqual(
      r.body.emisiones.map((x) => [x.estado, x.venta_ids]),
      [
        ["autorizada", [v1]],
        ["rechazada", [v2]],
      ],
    );
    assert.equal(
      r.body.error,
      `Se frenó en la venta N° ${v2}: queda 1 venta sin facturar. Revisá el motivo y volvé a facturarlas.`,
    );
    assert.equal(falso.pedidos.length, pedidos + 2, "la tercera no se mandó a ARCA");
    assert.equal(falso.ultimo(PV, 6), antes + 1, "el rechazo no consumió número");
    const sin = await pedir("GET", "/api/ventas?estado=sin_facturar", { token });
    const ids = sin.body.ventas.map((x) => x.id);
    assert.ok(!ids.includes(v1));
    assert.ok(ids.includes(v2) && ids.includes(v3));
  });

  test("rechazo de ARCA: errores tal cual + explicación; reintentar prepara de nuevo", async () => {
    const v = await nuevaVenta();
    const antes = falso.ultimo(PV, 6);
    falso.proximoCreate.push("rechazar");
    const r = await facturar({ venta_ids: [v], cliente_id: null, clase: "B" });
    const e = r.body.emisiones[0];
    assert.equal(e.estado, "rechazada");
    assert.equal(e.errores[0].code, 10246);
    assert.match(e.mensaje, /10246/);
    assert.match(e.explicacion, /5616/);
    assert.equal(e.cae, null);
    assert.equal(falso.ultimo(PV, 6), antes, "el número no se consumió");
    const sin = await pedir("GET", "/api/ventas?estado=sin_facturar", { token });
    assert.ok(
      sin.body.ventas.some((x) => x.id === v),
      "la venta sigue sin facturar",
    );

    const re = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(re.status, 200, JSON.stringify(re.body));
    assert.equal(re.body.emision.estado, "autorizada");
    assert.notEqual(re.body.emision.id, e.id);
    assert.equal(re.body.emision.numero, antes + 1);
  });

  test("corte de red después de autorizar: a_confirmar y la reconciliación confirma el MISMO CAE", async () => {
    const v = await nuevaVenta();
    falso.proximoCreate.push("cortar_despues");
    const r = await facturar({ venta_ids: [v], cliente_id: null, clase: "B" });
    const e = r.body.emisiones[0];
    assert.equal(e.estado, "a_confirmar");
    assert.ok(e.numero);
    assert.match(e.explicacion, /confirm/i);
    const caeEnArca = falso.comprobantes.get(`${PV}|6|${e.numero}`).codAutorizacion;

    // Mientras está a confirmar, la venta no se puede volver a facturar.
    const otra = await facturar({ venta_ids: [v], cliente_id: null, clase: "B" });
    assert.equal(otra.status, 409);

    const pedidos = falso.pedidos.length;
    const re = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(re.body.emision.estado, "autorizada");
    assert.equal(re.body.emision.cae, caeEnArca);
    assert.equal(re.body.emision.numero, e.numero);
    assert.equal(falso.pedidos.length, pedidos, "no se pidió otro CAE");
  });

  test("corte de red antes de llegar: no figura y el último es menor → se pide el número de nuevo", async () => {
    const v = await nuevaVenta();
    falso.proximoCreate.push("cortar_antes");
    const e = (await facturar({ venta_ids: [v], cliente_id: null, clase: "B" })).body.emisiones[0];
    assert.equal(e.estado, "a_confirmar");
    assert.equal(falso.ultimo(PV, 6), e.numero - 1);
    // Antes de 5 minutos el número no se descarta (ARCA puede estar procesándolo): sigue a confirmar.
    const pedidos = falso.pedidos.length;
    const pronto = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(pronto.status, 200, JSON.stringify(pronto.body));
    assert.equal(pronto.body.emision.estado, "a_confirmar");
    assert.equal(pronto.body.emision.numero, e.numero);
    assert.match(pronto.body.emision.mensaje, /ARCA puede estar procesando todavía/);
    assert.equal(falso.pedidos.length, pedidos, "no se pidió otro CAE");
    assert.ok(falso.llamadas.includes(`getVoucherInfo ${e.numero} ${PV} 6`));

    // Pasados los 5 minutos: se descarta y se pide el número de nuevo.
    sqlLocal(
      `update facturacion_emisiones set numero_registrado_en = now() - interval '6 minutes' where id = ${e.id}`,
    );
    const re = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(re.body.emision.estado, "autorizada");
    assert.equal(re.body.emision.numero, e.numero);
  });

  test("no figura pero el último ≥ número: NO se pide otro; bloquea el punto y tipo hasta confirmar", async () => {
    const v = await nuevaVenta();
    falso.proximoCreate.push("cortar_despues");
    const e = (await facturar({ venta_ids: [v], cliente_id: null, clase: "B" })).body.emisiones[0];
    assert.equal(e.estado, "a_confirmar");

    falso.consultaCiega = true;
    const pedidos = falso.pedidos.length;
    const re = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(re.status, 200);
    assert.equal(re.body.emision.estado, "a_confirmar");
    assert.match(re.body.emision.mensaje, /reintentá en unos minutos/i);
    assert.equal(falso.pedidos.length, pedidos);

    // Otra Factura B del mismo punto: primero reconcilia la pendiente y, como no se puede, no emite.
    const otraVenta = await nuevaVenta();
    const bloqueada = await facturar({ venta_ids: [otraVenta], cliente_id: null, clase: "B" });
    assert.equal(bloqueada.status, 409);
    assert.match(bloqueada.body.error, /confirm/i);
    assert.equal(falso.pedidos.length, pedidos);

    falso.consultaCiega = false;
    const ok = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    assert.equal(ok.body.emision.estado, "autorizada");
    const ahora = await facturar({ venta_ids: [otraVenta], cliente_id: null, clase: "B" });
    assert.equal(ahora.body.emisiones[0].estado, "autorizada");
  });

  test("al facturar otra venta, primero se confirma sola la emisión a confirmar del mismo punto y tipo", async () => {
    const v1 = await nuevaVenta();
    falso.proximoCreate.push("cortar_despues");
    const pendiente = (await facturar({ venta_ids: [v1], cliente_id: null, clase: "B" })).body
      .emisiones[0];
    assert.equal(pendiente.estado, "a_confirmar");
    const v2 = await nuevaVenta();
    const r = await facturar({ venta_ids: [v2], cliente_id: null, clase: "B" });
    assert.equal(r.body.emisiones[0].estado, "autorizada");
    assert.equal(r.body.emisiones[0].numero, pendiente.numero + 1);
    const det = await pedir("GET", `/api/emisiones/${pendiente.id}`, { token });
    assert.equal(det.body.estado, "autorizada");
    assert.equal(
      det.body.cae,
      falso.comprobantes.get(`${PV}|6|${pendiente.numero}`).codAutorizacion,
    );
  });

  test("sin red al consultar: sigue a confirmar con la explicación", async () => {
    const v = await nuevaVenta();
    falso.proximoCreate.push("cortar_despues");
    const e = (await facturar({ venta_ids: [v], cliente_id: null, clase: "B" })).body.emisiones[0];
    falso.sinRed = true;
    const re = await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token });
    falso.sinRed = false;
    assert.equal(re.body.emision.estado, "a_confirmar");
    assert.match(re.body.emision.explicacion, /internet/);
    assert.equal(
      (await pedir("POST", `/api/emisiones/${e.id}/reintentar`, { token })).body.emision.estado,
      "autorizada",
    );
  });

  test("nota de crédito de una venta facturada y anulada", async () => {
    const v = await nuevaVenta();
    const f = (await facturar({ venta_ids: [v], cliente_id: null, clase: "B" })).body.emisiones[0];
    await rpcOk(admin, "anular_venta", { p_venta_id: v, p_motivo: "Prueba de nota de crédito" });
    const pend = await pedir("GET", "/api/ventas?estado=nc_pendiente", { token });
    assert.ok(pend.body.ventas.some((x) => x.id === v));

    const r = await pedir("POST", "/api/notas-credito", { token, body: { venta_id: v } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    const nc = r.body.emision;
    assert.equal(nc.estado, "autorizada");
    assert.equal(nc.tipo, "nota_credito");
    assert.equal(nc.cbte_tipo, 8);
    assert.equal(nc.total, 12100);
    assert.deepEqual(falso.pedidos.at(-1).CbtesAsoc, [
      { Tipo: 6, PtoVta: PV, Nro: f.numero, Cuit: CUIT, CbteFch: f.fecha.replaceAll("-", "") },
    ]);
    const det = await pedir("GET", `/api/emisiones/${nc.id}`, { token });
    assert.equal(det.body.asociada.numero_formateado, f.numero_formateado);
    const facturadas = await pedir("GET", "/api/ventas?estado=facturadas", { token });
    const venta = facturadas.body.ventas.find((x) => x.id === v);
    assert.equal(venta.nc.tipo, 8);
    assert.equal(venta.nc.clase, "B");
    assert.equal(
      (await pedir("POST", "/api/notas-credito", { token, body: { venta_id: v } })).status,
      409,
    );
  });

  test("nota de crédito A (código 3) de una Factura A anulada, con el mismo receptor", async () => {
    const v = await nuevaVenta();
    const f = (await facturar({ venta_ids: [v], cliente_id: clienteRi.id, clase: "A" })).body
      .emisiones[0];
    assert.equal(f.cbte_tipo, 1);
    await rpcOk(admin, "anular_venta", { p_venta_id: v, p_motivo: "Prueba de NC A" });
    const r = await pedir("POST", "/api/notas-credito", { token, body: { venta_id: v } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.emision.estado, "autorizada");
    assert.equal(r.body.emision.cbte_tipo, 3);
    assert.equal(r.body.emision.clase, "A");
    const pedido = falso.pedidos.at(-1);
    assert.equal(pedido.CbteTipo, 3);
    assert.equal(pedido.DocTipo, 80);
    assert.equal(pedido.DocNro, Number(CUIT_RI));
    assert.equal(pedido.CondicionIVAReceptorId, 1);
    assert.deepEqual(pedido.Iva, [{ Id: 5, BaseImp: 10000, Importe: 2100 }]);
    assert.deepEqual(pedido.CbtesAsoc, [
      { Tipo: 1, PtoVta: PV, Nro: f.numero, Cuit: CUIT, CbteFch: f.fecha.replaceAll("-", "") },
    ]);
    // Una venta sin anular no tiene NC.
    const viva = await nuevaVenta();
    await facturar({ venta_ids: [viva], cliente_id: null, clase: "B" });
    assert.equal(
      (await pedir("POST", "/api/notas-credito", { token, body: { venta_id: viva } })).status,
      409,
    );
  });

  test("empresa: estado, ventas filtradas y la factura queda en Facturas A para el depósito (migración 73)", async () => {
    const cuitEmpresa = cuitAlAzar();
    const empresa = await rpcOk(admin, "crear_empresa", {
      p_razon_social: `Transportes ${sufijo} SA`,
      p_cuit: cuitEmpresa,
    });
    const empresaId = Number((Array.isArray(empresa) ? empresa[0] : empresa).id);
    const ventaDeEmpresa = async () =>
      Number(
        (
          await rpcOk(admin, "registrar_venta", {
            p_turno_id: turnoId,
            p_servicio_id: servicioId,
            p_medio_pago: "transferencia",
            p_patente: `EM${String(Math.floor(Math.random() * 1e6)).padStart(6, "0")}`,
            p_cliente_transferencia: "empresa",
            p_empresa_id: empresaId,
            p_transferencia_pagada: false,
          })
        ).id,
      );
    const [v1, v2] = [await ventaDeEmpresa(), await ventaDeEmpresa()];

    // Estado de la empresa: dos ventas sin facturar y sin cobrar, todavía sin cliente ni facturas.
    const lista = await pedir(
      "GET",
      `/api/empresas?buscar=${encodeURIComponent(`Transportes ${sufijo}`)}`,
      {
        token,
      },
    );
    assert.equal(lista.status, 200, JSON.stringify(lista.body));
    const fila = lista.body.empresas.find((e) => e.id === empresaId);
    assert.deepEqual(
      [fila.sin_facturar, fila.pendientes, fila.cliente_id, fila.facturas_cantidad, fila.facturas],
      [{ cantidad: 2, total: 24200 }, { cantidad: 2, total: 24200 }, null, 0, null],
    );
    assert.equal((await pedir("GET", "/api/empresas/abc", { token })).status, 400);
    assert.equal((await pedir("GET", "/api/empresas/999999999", { token })).status, 404);

    // Ventas de esa empresa solamente.
    const ventas = await pedir("GET", `/api/ventas?estado=sin_facturar&empresa=${empresaId}`, {
      token,
    });
    assert.deepEqual(ventas.body.ventas.map((v) => v.id).sort(), [v1, v2].sort());
    assert.ok(ventas.body.ventas.every((v) => v.empresa.id === empresaId && v.factura_a === null));

    // A consumidor final no: la base lo rechaza.
    const aCf = await facturar({
      venta_ids: [v1, v2],
      cliente_id: null,
      clase: "B",
      agrupar: true,
    });
    assert.equal(aCf.status, 409);
    assert.match(aCf.body.error, /facturalas a esa empresa, con su CUIT/);

    // Cliente con el CUIT de la empresa y Factura A agrupada.
    const alta = await pedir("POST", "/api/clientes", {
      token,
      body: {
        nombre: `Transportes ${sufijo} SA`,
        doc_tipo: 80,
        doc_nro: cuitEmpresa,
        condicion_iva_id: 1,
      },
    });
    assert.equal(alta.status, 201, JSON.stringify(alta.body));
    const r = await facturar({
      venta_ids: [v1, v2],
      cliente_id: alta.body.id,
      clase: "A",
      agrupar: true,
    });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    const e = r.body.emisiones[0];
    assert.equal(e.estado, "autorizada");

    const detalle = await pedir("GET", `/api/empresas/${empresaId}`, { token });
    assert.equal(detalle.status, 200, JSON.stringify(detalle.body));
    assert.equal(detalle.body.sin_facturar.cantidad, 0);
    assert.equal(detalle.body.cliente_id, alta.body.id);
    assert.equal(detalle.body.facturas.length, 1);
    const fa = detalle.body.facturas[0];
    assert.deepEqual(
      [
        fa.numero,
        fa.total,
        fa.pendiente,
        fa.cantidad_ventas,
        fa.estado,
        fa.emitida_en_arca,
        fa.homologacion,
      ],
      [`A ${e.numero_formateado}`, 24200, 24200, 2, "pendiente", true, true],
    );
    const facturadas = await pedir("GET", `/api/ventas?estado=facturadas&empresa=${empresaId}`, {
      token,
    });
    assert.ok(
      facturadas.body.ventas.every(
        (v) =>
          v.factura_a?.id === fa.id && v.factura_a.numero === fa.numero && !v.factura_a.depositada,
      ),
    );

    // El admin la ve en Facturas A y marca el depósito: la app la ve depositada.
    const { data: enAdmin, error } = await admin
      .from("v_facturas_a")
      .select("id, emision_id, estado")
      .eq("id", fa.id)
      .single();
    assert.ifError(error);
    assert.deepEqual(enAdmin, { id: fa.id, emision_id: e.id, estado: "pendiente" });
    await rpcOk(admin, "marcar_factura_a_depositada", { p_factura_id: fa.id });
    const despues = await pedir("GET", `/api/empresas/${empresaId}`, { token });
    assert.equal(despues.body.facturas[0].estado, "pagada");
    assert.ok(despues.body.facturas[0].depositada_en);
    assert.equal(despues.body.pendientes.cantidad, 0);
  });

  test("historial con filtro y cursor", async () => {
    const todas = await pedir("GET", "/api/emisiones?limite=2", { token });
    assert.equal(todas.body.emisiones.length, 2);
    assert.ok(todas.body.siguiente);
    const sig = await pedir("GET", `/api/emisiones?limite=2&cursor=${todas.body.siguiente}`, {
      token,
    });
    assert.ok(sig.body.emisiones.every((x) => x.id < todas.body.siguiente));
    const rech = await pedir("GET", "/api/emisiones?estado=rechazada", { token });
    assert.ok(rech.body.emisiones.every((x) => x.estado === "rechazada"));
    assert.equal((await pedir("GET", "/api/emisiones?estado=raro", { token })).status, 400);
    assert.equal((await pedir("GET", "/api/ventas?desde=2026-13-01", { token })).status, 400);
    const vend = await pedir("GET", "/api/vendedores", { token });
    assert.ok(vend.body.some((x) => x.nombre));
  });
});

describe("prueba y ambientes", () => {
  test("factura B de prueba ($ 121) en homologación", async () => {
    const r = await pedir("POST", "/api/facturas/prueba", { token, body: { clase: "B" } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.emision.estado, "autorizada");
    assert.equal(r.body.emision.prueba, true);
    assert.equal(r.body.emision.total, 121);
    const a = await pedir("POST", "/api/facturas/prueba", {
      token,
      body: { clase: "A", cliente: { doc_nro: CUIT_RI, nombre: "Prueba A" } },
    });
    assert.equal(a.body.emision.cbte_tipo, 1);
    assert.equal(a.body.emision.estado, "autorizada");
  });

  test("script prueba:homologacion: ingresa con email y contraseña, emite la B de $ 121 y devuelve el CAE", async () => {
    const deps = {
      rpc: entorno.rpc,
      supabaseAnon: createClient(sb.url, sb.anon, {
        auth: { persistSession: false, autoRefreshToken: false },
      }),
      email: "admin@vtv.local",
      password: "admin1234",
      obtenerArca: crearAccesoArca({ dirCerts: entorno.dirCerts, crearArca: () => falso })
        .obtenerArca,
    };
    const e = await emitirFacturaPrueba(deps);
    assert.equal(e.estado, "autorizada");
    assert.match(e.cae, /^\d{14}$/);
    assert.equal(Number(e.total), 121);
    assert.equal(e.prueba, true);
    await assert.rejects(
      emitirFacturaPrueba({ ...deps, password: "mala" }),
      /Email o contraseña incorrectos/,
    );
    await assert.rejects(
      emitirFacturaPrueba({ ...deps, email: "cajero@vtv.local", password: "cajero1234" }),
      /no está habilitado para facturar/,
    );
    scriptDeps = deps;
  });

  test("pasar a producción exige la frase, el certificado de producción; volver con confirmacion null", async () => {
    const sinCert = await pedir("POST", "/api/configuracion/ambiente", {
      token,
      body: { ambiente: "produccion", confirmacion: FRASE },
    });
    assert.equal(sinCert.status, 409);
    assert.match(sinCert.body.error, /certificado/);

    const gen = await pedir("POST", "/api/certificados/generar", {
      token,
      body: { ambiente: "produccion", alias: "vtvprod" },
    });
    assert.equal(gen.status, 200);
    const clave = forge.pki.privateKeyFromPem(
      (await pedir("GET", "/api/certificados/produccion/clave.key", { token })).texto,
    );
    const claves = { privateKey: clave, publicKey: forge.pki.setRsaPublicKey(clave.n, clave.e) };
    const subir = await pedir("POST", "/api/certificados/subir", {
      token,
      body: { ambiente: "produccion", certificado: generarPar({ cuit: CUIT, claves }).certPem },
    });
    assert.equal(subir.status, 200, JSON.stringify(subir.body));

    const sinFrase = await pedir("POST", "/api/configuracion/ambiente", {
      token,
      body: { ambiente: "produccion", confirmacion: "si" },
    });
    assert.equal(sinFrase.status, 409);
    const prod = await pedir("POST", "/api/configuracion/ambiente", {
      token,
      body: { ambiente: "produccion", confirmacion: FRASE },
    });
    assert.equal(prod.status, 200, JSON.stringify(prod.body));
    assert.equal(prod.body.ambiente, "produccion");
    assert.equal((await pedir("GET", "/api/estado", { token })).body.ambiente, "produccion");

    const prueba = await pedir("POST", "/api/facturas/prueba", { token, body: { clase: "B" } });
    assert.equal(prueba.status, 409);
    assert.match(prueba.body.error, /homologación/);
    await assert.rejects(emitirFacturaPrueba(scriptDeps), /PRODUCCIÓN/);

    const vuelta = await pedir("POST", "/api/configuracion/ambiente", {
      token,
      body: { ambiente: "homologacion", confirmacion: null },
    });
    assert.equal(vuelta.status, 200, JSON.stringify(vuelta.body));
    assert.equal(vuelta.body.ambiente, "homologacion");
  });
});
