import { Ban } from "lucide-react";
import { useState } from "react";
import { Cargando } from "@/compartido/componentes/Cargando";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Button } from "@/compartido/ui/button";
import { useVentasDeTurno, type Venta } from "@/modulos/caja/api/consultas";
import { ContadorFiltrado } from "@/modulos/caja/componentes/ContadorFiltrado";
import { FiltrosVentas } from "@/modulos/caja/componentes/FiltrosVentas";
import { DialogoCertificadosServicios } from "@/modulos/caja/componentes/DialogoCertificadosServicios";
import { ResumenVentasTurno } from "@/modulos/caja/componentes/ResumenVentasTurno";
import { TablaVentas } from "@/modulos/caja/componentes/TablaVentas";
import {
  filtrarGastos,
  filtrarVentas,
  hayFiltros,
  SIN_FILTROS,
  type FiltroVentas,
  type Mostrar,
} from "@/modulos/caja/lib/filtrar-ventas";
import { DialogoAnularVenta } from "@/modulos/caja/componentes/DialogoAnularVenta";
import { useGastosDeTurno } from "@/modulos/gastos/api/consultas";
import { TablaGastos } from "@/modulos/gastos/componentes/TablaGastos";

/**
 * Gastos del turno: fecha y hora, rubro y subcategoría, nota, con qué se pagó, quién lo cargó, monto
 * y estado (anulado / corregido). Filtrados por medio de pago con los mismos filtros de las ventas.
 */
function GastosDelTurno({ turnoId, filtro }: { turnoId: number; filtro: FiltroVentas }) {
  const gastos = useGastosDeTurno(turnoId);
  return (
    <section aria-labelledby="titulo-gastos-turno" className="flex flex-col gap-3">
      <h3 id="titulo-gastos-turno" className="text-base font-semibold">
        Gastos
      </h3>
      {gastos.isPending ? (
        <Cargando texto="Cargando gastos…" />
      ) : gastos.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(gastos.error)}</AlertDescription>
        </Alert>
      ) : (
        <>
          <ContadorFiltrado
            tipo="gasto"
            filtradas={filtrarGastos(gastos.data.pages.flat(), filtro)}
            total={gastos.data.pages.flat().length}
            hayFiltros={filtro.medio !== null}
          />
          <TablaGastos
            gastos={filtrarGastos(gastos.data.pages.flat(), filtro)}
            conUsuario
            vacio={
              filtro.medio !== null
                ? "No hay gastos en este turno con esos filtros."
                : "No se cargaron gastos en este turno."
            }
          />
          {gastos.hasNextPage && (
            <Button
              variant="outline"
              className="self-center"
              disabled={gastos.isFetchingNextPage}
              onClick={() => void gastos.fetchNextPage()}
            >
              {gastos.isFetchingNextPage ? "Cargando…" : "Ver más gastos"}
            </Button>
          )}
        </>
      )}
    </section>
  );
}

/**
 * Ventas y gastos de un turno con filtros ("Mostrar": ventas y gastos, solo ventas o solo gastos;
 * patente, categoría y medio), el estado de la factura de cada venta y "Anular" (solo admin).
 */
export function VentasDelTurno({ turnoId }: { turnoId: number }) {
  const ventas = useVentasDeTurno(turnoId);
  const [anulando, setAnulando] = useState<Venta | null>(null);
  const [filtro, setFiltro] = useState<FiltroVentas>(SIN_FILTROS);
  const [mostrar, setMostrar] = useState<Mostrar>("todo");

  if (ventas.isPending) return <Cargando texto="Cargando ventas…" />;
  if (ventas.isError) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(ventas.error)}</AlertDescription>
      </Alert>
    );
  }
  const filtradas = filtrarVentas(ventas.data, filtro);

  return (
    <div className="flex flex-col gap-3">
      <div className="flex flex-wrap items-end gap-3">
        <ResumenVentasTurno turnoId={turnoId} />
        <DialogoCertificadosServicios turnoId={turnoId} />
      </div>
      <FiltrosVentas
        ventas={ventas.data}
        onCambiar={setFiltro}
        mostrar={{ valor: mostrar, onCambiar: setMostrar }}
      />
      {mostrar !== "gastos" && (
        <section aria-labelledby="titulo-ventas-lista" className="flex flex-col gap-3">
          <h3 id="titulo-ventas-lista" className="text-base font-semibold">
            Ventas
          </h3>
          <ContadorFiltrado
            tipo="venta"
            filtradas={filtradas}
            total={ventas.data.length}
            hayFiltros={hayFiltros(filtro)}
          />
          <TablaVentas
            ventas={filtradas}
            vacio={hayFiltros(filtro) ? "No hay ventas en este turno con esos filtros." : undefined}
            acciones={(venta) =>
              !venta.anulada && (
                <Button
                  variant="ghost"
                  size="sm"
                  aria-label={`Anular venta N° ${String(venta.id)}`}
                  onClick={() => {
                    setAnulando(venta);
                  }}
                >
                  <Ban aria-hidden />
                  Anular
                </Button>
              )
            }
          />
        </section>
      )}
      {mostrar !== "ventas" && <GastosDelTurno turnoId={turnoId} filtro={filtro} />}
      {anulando && (
        <DialogoAnularVenta
          venta={anulando}
          onCerrar={() => {
            setAnulando(null);
          }}
        />
      )}
    </div>
  );
}
