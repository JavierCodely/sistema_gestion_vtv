import { useState } from "react";
import { toast } from "sonner";
import { Cargando } from "@/compartido/componentes/Cargando";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import {
  useFijarVentasFacturaA,
  useVentasDeFactura,
  type FacturaA,
  type VentaDeEmpresa,
} from "../api/facturas";
import { SelectorVentas } from "./SelectorVentas";

function Formulario({
  factura,
  enFactura,
  sinFactura,
  fijar,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id">;
  enFactura: VentaDeEmpresa[];
  sinFactura: VentaDeEmpresa[];
  fijar: ReturnType<typeof useFijarVentasFacturaA>;
  onCerrar: () => void;
}) {
  const [elegidas, setElegidas] = useState<Set<number>>(() => new Set(enFactura.map((v) => v.id)));
  const [error, setError] = useState<string | null>(null);
  const unaVez = useEnvioUnico();

  async function guardar() {
    if (elegidas.size === 0) {
      setError("Una factura no puede quedar sin ventas: si no va más, eliminala.");
      return;
    }
    setError(null);
    try {
      await fijar.mutateAsync({ facturaId: factura.id, ventaIds: [...elegidas] });
      toast.success("Ventas de la factura guardadas.");
      onCerrar();
    } catch (e) {
      setError(mensajeDeError(e));
    }
  }

  return (
    <form
      className="flex flex-col gap-4"
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        void unaVez(guardar);
      }}
    >
      <SelectorVentas
        idBase="editar-factura"
        ventas={[...enFactura, ...sinFactura]}
        elegidas={elegidas}
        onCambiar={setElegidas}
      />
      <ErrorFormulario mensaje={error} />
      <DialogFooter>
        <Button type="submit" disabled={fijar.isPending}>
          {fijar.isPending ? "Guardando…" : "Guardar ventas"}
        </Button>
      </DialogFooter>
    </form>
  );
}

/**
 * Cambiar las ventas de una factura A sin depositar (`fijar_ventas_factura_a`): las que ya tiene,
 * marcadas, y las de la empresa sin factura para sumar. Mientras se guarda no se cierra (Esc, la X
 * o clic afuera): la mutación vive acá para saber si está en curso.
 */
export function DialogoVentasFactura({
  factura,
  sinFactura,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id" | "numero">;
  sinFactura: VentaDeEmpresa[];
  onCerrar: () => void;
}) {
  const enFactura = useVentasDeFactura(factura.id);
  const fijar = useFijarVentasFacturaA();
  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !fijar.isPending) onCerrar();
      }}
    >
      <DialogContent className="max-h-[90svh] overflow-y-auto sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>
            Ventas de la factura {factura.numero ?? `#${String(factura.id)}`}
          </DialogTitle>
          <DialogDescription>
            Marcá las ventas que van en la factura. Se puede cambiar mientras no esté depositada.
          </DialogDescription>
        </DialogHeader>
        {enFactura.isPending ? (
          <Cargando texto="Cargando ventas…" />
        ) : enFactura.isError ? (
          <ErrorFormulario mensaje={mensajeDeError(enFactura.error)} />
        ) : (
          <Formulario
            factura={factura}
            enFactura={enFactura.data}
            sinFactura={sinFactura}
            fijar={fijar}
            onCerrar={onCerrar}
          />
        )}
      </DialogContent>
    </Dialog>
  );
}
