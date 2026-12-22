import { screen, waitFor, within } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { TablaVentas } from "@/modulos/caja/componentes/TablaVentas";
import { renderConQuery } from "@tests/soporte/render";
import {
  argumentosRpc,
  llamadas,
  reiniciarSupabaseFalso,
  responderRpc,
} from "@tests/soporte/supabase-falso";
import { ventaDePrueba } from "../ventas/datos";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

beforeEach(() => {
  reiniciarSupabaseFalso();
  responderRpc("nombre_usuario", { data: "Ana Pérez" });
});

describe("TablaVentas", () => {
  it("en el celular cada venta es una tarjeta: cada celda lleva la etiqueta de su columna", () => {
    renderConQuery(
      <TablaVentas
        ventas={[ventaDePrueba({ id: 1 })]}
        acciones={() => <button type="button">Anular</button>}
      />,
    );
    expect(screen.getByRole("table")).toHaveClass("max-md:[&>thead]:hidden");
    const celdas = Array.from(screen.getByTestId("venta-1").querySelectorAll("td"));
    expect(
      celdas.map((c) => c.dataset.label ?? (c.hasAttribute("data-acciones") ? "·" : "")),
    ).toEqual([
      "Venta N°",
      "Hora",
      "Vendió",
      "Servicio",
      "Patente",
      "Certificado",
      "Medio",
      "Descuento",
      "Precio",
      "Estado",
      "Factura",
      "·",
    ]);
    // Sin certificado, descuento, estado ni factura: esas líneas no se muestran en el celular.
    for (const etiqueta of ["Certificado", "Descuento", "Estado", "Factura"]) {
      expect(celdas.find((c) => c.dataset.label === etiqueta)).toHaveClass("max-md:hidden!");
    }
    expect(celdas.find((c) => c.dataset.label === "Patente")).not.toHaveClass("max-md:hidden!");
  });

  it("medio: QR/Móvil y Transferencia con el cliente y, sin cobrar, la marca Pendiente", async () => {
    responderRpc("nombre_empresa", { data: "Transportes Sur SA" });
    renderConQuery(
      <TablaVentas
        ventas={[
          ventaDePrueba({ id: 1, medio_pago: "qr" }),
          ventaDePrueba({
            id: 2,
            medio_pago: "transferencia",
            cliente_transferencia: "empresa",
            empresa_id: 3,
            cobrada_en: null,
          }),
          ventaDePrueba({
            id: 3,
            medio_pago: "transferencia",
            cliente_transferencia: "consumidor_final",
            cobrada_en: "2026-11-20T12:30:00Z",
          }),
        ]}
      />,
    );
    const medio = (id: number) =>
      screen.getByTestId(`venta-${String(id)}`).querySelector('td[data-label="Medio"]');
    expect(medio(1)).toHaveTextContent("QR/Móvil");
    expect(medio(2)).toHaveTextContent("Transferencia");
    // La razón social viene de `nombre_empresa` (migración 66): también para el cajero, que no lee
    // la tabla `empresas`.
    await waitFor(() => {
      expect(medio(2)).toHaveTextContent("Transportes Sur SA");
    });
    expect(argumentosRpc("nombre_empresa")).toEqual({ p_empresa_id: 3 });
    expect(within(medio(2) as HTMLElement).getByText("Pendiente")).toBeInTheDocument();
    expect(medio(3)).toHaveTextContent("Consumidor final");
    expect(within(medio(3) as HTMLElement).queryByText("Pendiente")).toBeNull();
  });

  it("una transferencia anulada sin cobrar no lleva la marca Pendiente", async () => {
    responderRpc("nombre_empresa", { data: "Transportes Sur SA" });
    renderConQuery(
      <TablaVentas
        ventas={[
          ventaDePrueba({
            id: 4,
            medio_pago: "transferencia",
            cliente_transferencia: "empresa",
            empresa_id: 3,
            cobrada_en: null,
            anulada: true,
            anulada_motivo: "Error",
          }),
        ]}
      />,
    );
    const medio = screen.getByTestId("venta-4").querySelector('td[data-label="Medio"]');
    await waitFor(() => {
      expect(medio).toHaveTextContent("Transportes Sur SA");
    });
    expect(within(medio as HTMLElement).queryByText("Pendiente")).toBeNull();
  });

  it('transferencia de una empresa que no se puede mostrar (la BD devuelve NULL): "Empresa"', async () => {
    responderRpc("nombre_empresa", { data: null });
    renderConQuery(
      <TablaVentas
        ventas={[
          ventaDePrueba({
            id: 4,
            medio_pago: "transferencia",
            cliente_transferencia: "empresa",
            empresa_id: 3,
            cobrada_en: "2026-11-21T12:30:00Z",
          }),
        ]}
      />,
    );
    const medio = screen.getByTestId("venta-4").querySelector('td[data-label="Medio"]');
    await waitFor(() => {
      expect(medio).toHaveTextContent("Empresa");
    });
    expect(medio).not.toHaveTextContent("…");
  });

  it("marca las condicionales (hasta cuándo) y las vueltas sin cargo", () => {
    renderConQuery(
      <TablaVentas
        ventas={[
          ventaDePrueba({ id: 1, condicional_vence: "2026-12-02" }),
          ventaDePrueba({ id: 2, precio: 0, vuelta_de: 1 }),
          ventaDePrueba({ id: 3 }),
        ]}
      />,
    );
    expect(screen.getByTestId("venta-1")).toHaveTextContent("Condicional hasta 02/12/2026");
    expect(screen.getByTestId("venta-2")).toHaveTextContent("Vuelta de condicional");
    expect(screen.getByTestId("venta-3")).not.toHaveTextContent("ondicional");
  });

  it("una condicional al 50% muestra lo que paga al volver", () => {
    renderConQuery(
      <TablaVentas
        ventas={[
          ventaDePrueba({
            id: 1,
            precio: 35500,
            condicional_vence: "2026-12-02",
            condicional_saldo: 35500,
          }),
          ventaDePrueba({ id: 2, condicional_vence: "2026-12-02", condicional_saldo: 0 }),
        ]}
      />,
    );
    expect(screen.getByTestId("venta-1").textContent.replace(/\s/g, " ")).toContain(
      "Al 50%: al volver paga $ 35.500,00",
    );
    expect(screen.getByTestId("venta-2")).not.toHaveTextContent("Al 50%");
  });

  describe("columna Factura (la emite la app de facturación; acá solo se muestra)", () => {
    function celdaFactura(id: number): HTMLElement {
      const celda = Array.from(
        screen.getByTestId(`venta-${String(id)}`).querySelectorAll("td"),
      ).find((c) => c.dataset.label === "Factura");
      if (!celda) throw new Error("Falta la celda Factura");
      return celda;
    }

    beforeEach(() => {
      renderConQuery(
        <TablaVentas
          ventas={[
            ventaDePrueba({ id: 1, factura_tipo: 1, factura_pto_vta: 3, factura_numero: 12 }),
            ventaDePrueba({
              id: 2,
              factura_tipo: 6,
              factura_pto_vta: 12345,
              factura_numero: 98765432,
            }),
            ventaDePrueba({
              id: 3,
              anulada: true,
              factura_tipo: 6,
              factura_pto_vta: 3,
              factura_numero: 13,
            }),
            ventaDePrueba({
              id: 4,
              anulada: true,
              factura_tipo: 6,
              factura_pto_vta: 3,
              factura_numero: 14,
              nc_cae: "76123456789013",
            }),
            ventaDePrueba({ id: 5 }),
            ventaDePrueba({ id: 6, anulada: true }),
          ]}
        />,
      );
    });

    it("tiene encabezado propio", () => {
      expect(screen.getByRole("columnheader", { name: "Factura" })).toBeInTheDocument();
    });

    it("Factura A (tipo 1) con punto de venta de 5 dígitos y número de 8", () => {
      expect(celdaFactura(1)).toHaveTextContent(/^Factura A 00003-00000012$/);
      expect(celdaFactura(1)).not.toHaveClass("max-md:hidden!");
    });

    it("Factura B (tipo 6)", () => {
      expect(celdaFactura(2)).toHaveTextContent(/^Factura B 12345-98765432$/);
    });

    it("anulada con factura y sin nota de crédito: NC pendiente", () => {
      expect(celdaFactura(3)).toHaveTextContent("Factura B 00003-00000013");
      expect(within(celdaFactura(3)).getByText("NC pendiente")).toBeInTheDocument();
      // No se tacha: la nota de crédito pendiente tiene que leerse.
      expect(celdaFactura(3)).not.toHaveClass("line-through");
    });

    it("con la nota de crédito autorizada: NC emitida", () => {
      expect(within(celdaFactura(4)).getByText("NC emitida")).toBeInTheDocument();
      expect(celdaFactura(4)).not.toHaveTextContent("NC pendiente");
    });

    it("sin factura: — (también anulada) y ningún botón de facturar", () => {
      expect(celdaFactura(5)).toHaveTextContent(/^—$/);
      expect(celdaFactura(6)).toHaveTextContent(/^—$/);
      expect(celdaFactura(5)).toHaveClass("max-md:hidden!");
      expect(screen.queryByRole("button")).not.toBeInTheDocument();
      expect(screen.queryByRole("link")).not.toBeInTheDocument();
    });
  });

  describe("facturas de homologación", () => {
    const ventas = [
      ventaDePrueba({ id: 1, factura_tipo: 6, factura_pto_vta: 3, factura_numero: 12 }),
      ventaDePrueba({ id: 2 }),
    ];
    function celda(id: number): HTMLElement {
      const td = screen
        .getByTestId(`venta-${String(id)}`)
        .querySelector<HTMLElement>('td[data-label="Factura"]');
      if (!td) throw new Error("Falta la celda Factura");
      return td;
    }
    const consulto = () =>
      waitFor(() => {
        expect(llamadas.some((l) => l.tabla === "rpc:facturacion_en_homologacion")).toBe(true);
      });

    it("en homologación marca la factura como de prueba, solo si la venta tiene factura", async () => {
      responderRpc("facturacion_en_homologacion", { data: true });
      renderConQuery(<TablaVentas ventas={ventas} />);
      expect(await within(celda(1)).findByText("Prueba (homologación)")).toBeInTheDocument();
      expect(celda(2)).toHaveTextContent(/^—$/);
    });

    it("en producción no marca nada", async () => {
      responderRpc("facturacion_en_homologacion", { data: false });
      renderConQuery(<TablaVentas ventas={ventas} />);
      await consulto();
      expect(celda(1)).toHaveTextContent(/^Factura B 00003-00000012$/);
    });

    it("si no se puede saber, la tabla se muestra igual sin la marca", async () => {
      responderRpc("facturacion_en_homologacion", { error: { message: "sin conexión" } });
      renderConQuery(<TablaVentas ventas={ventas} />);
      await consulto();
      expect(celda(1)).toHaveTextContent(/^Factura B 00003-00000012$/);
      expect(screen.queryByText(/sin conexión/)).not.toBeInTheDocument();
    });
  });
});
