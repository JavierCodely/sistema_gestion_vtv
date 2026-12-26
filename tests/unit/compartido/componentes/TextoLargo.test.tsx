import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import { TextoLargo } from "@/compartido/componentes/TextoLargo";
import { esTextoLargo, LARGO_TEXTO_CORTO } from "@/compartido/lib/texto-largo";
import { TablaGastos } from "@/modulos/gastos/componentes/TablaGastos";
import type { Gasto } from "@/modulos/gastos/api/consultas";

const LARGA =
  "Se compraron repuestos para la línea 2: correa, filtro de aire y dos lámparas del frenómetro.";

describe("esTextoLargo", () => {
  it("corto hasta el límite y sin saltos de línea; largo si lo pasa o tiene saltos", () => {
    expect(esTextoLargo("a".repeat(LARGO_TEXTO_CORTO))).toBe(false);
    expect(esTextoLargo("a".repeat(LARGO_TEXTO_CORTO + 1))).toBe(true);
    expect(esTextoLargo("uno\ndos")).toBe(true);
  });
});

describe("TextoLargo", () => {
  it("un texto corto se muestra tal cual, sin botón; sin texto, una raya", () => {
    const { rerender } = render(<TextoLargo texto="Café" titulo="Nota" />);
    expect(screen.getByText("Café")).toBeInTheDocument();
    expect(screen.queryByRole("button")).not.toBeInTheDocument();
    rerender(<TextoLargo texto={null} titulo="Nota" />);
    expect(screen.getByText("—")).toBeInTheDocument();
  });

  it("un texto largo ocupa una línea y al tocarlo muestra el texto completo con los detalles", async () => {
    render(
      <TextoLargo
        texto={LARGA}
        titulo="Nota del gasto"
        detalles={[
          { etiqueta: "Fecha", valor: "20/11/2026 10:45" },
          { etiqueta: "Monto", valor: "$ 1.500,00" },
        ]}
      />,
    );
    const boton = screen.getByRole("button", {
      name: /^Nota del gasto: Se compraron.*ver completo/,
    });
    // Una sola línea con "…" (la fila no crece) y el texto entero al pasar el mouse.
    expect(boton).toHaveClass("truncate");
    expect(boton).toHaveAttribute("title", LARGA);

    await userEvent.click(boton);
    const ventana = screen.getByRole("dialog", { name: "Nota del gasto" });
    expect(within(ventana).getByTestId("texto-completo")).toHaveTextContent(LARGA);
    expect(within(ventana).getByText("Fecha")).toBeInTheDocument();
    expect(within(ventana).getByText("$ 1.500,00")).toBeInTheDocument();

    await userEvent.click(within(ventana).getByRole("button", { name: "Cerrar" }));
    expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
  });
});

function gasto(cambios: Partial<Gasto> = {}): Gasto {
  return {
    id: 9,
    fecha: "2026-11-20T13:45:00Z",
    turno_id: 5,
    socio_nombre: "Ana Pérez",
    caja_nombre: "Caja 1",
    usuario_nombre: "Carlos Demo",
    concepto: "Mantenimiento",
    detalle: "Repuestos",
    medio: "efectivo",
    monto: -1500,
    nota: "Café",
    anulada: false,
    motivo_anulacion: null,
    categoria_gasto_id: 3,
    reemplazado_por: null,
    corrige_a: null,
    ...cambios,
  };
}

describe("TablaGastos: nota y motivo largos", () => {
  it("la nota larga se abre con los datos del gasto; la corta queda igual", async () => {
    render(
      <TablaGastos
        gastos={[gasto({ id: 1, nota: LARGA }), gasto({ id: 2, nota: "Café" })]}
        completo
        vacio="—"
      />,
    );
    const corta = screen.getByTestId("gasto-2");
    expect(within(corta).getByText("Café")).toBeInTheDocument();
    expect(within(corta).queryByRole("button")).not.toBeInTheDocument();

    const fila = screen.getByTestId("gasto-1");
    await userEvent.click(within(fila).getByRole("button", { name: /^Nota del gasto:/ }));
    const ventana = screen.getByRole("dialog", { name: "Nota del gasto" });
    expect(within(ventana).getByTestId("texto-completo")).toHaveTextContent(LARGA);
    expect(within(ventana).getByText("Mantenimiento › Repuestos")).toBeInTheDocument();
    expect(within(ventana).getByText("Carlos Demo")).toBeInTheDocument();
    expect(within(ventana).getByText("Caja 1")).toBeInTheDocument();
    expect(within(ventana).getByText("Efectivo")).toBeInTheDocument();
  });

  it("el motivo largo de un gasto anulado también se abre entero", async () => {
    render(
      <TablaGastos gastos={[gasto({ id: 3, anulada: true, motivo_anulacion: LARGA })]} vacio="—" />,
    );
    await userEvent.click(screen.getByRole("button", { name: /^Motivo de la anulación:/ }));
    const ventana = screen.getByRole("dialog", { name: "Motivo de la anulación" });
    expect(within(ventana).getByTestId("texto-completo")).toHaveTextContent(LARGA);
    expect(within(ventana).getByText("Anulado")).toBeInTheDocument();
  });
});
