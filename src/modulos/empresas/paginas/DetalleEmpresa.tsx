import { ArrowLeft, Plus } from "lucide-react";
import { useState } from "react";
import { Link, useParams } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { formatearCuit } from "@/compartido/lib/cuit";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import { useEmpresa, type Empresa } from "../api/empresas";
import { useFacturasA, useVentasSinFactura } from "../api/facturas";
import { DialogoCrearFactura } from "../componentes/DialogoCrearFactura";
import { DialogoEmpresa } from "../componentes/DialogoEmpresa";
import { TablaVentasEmpresa } from "../componentes/TablaVentasEmpresa";
import { TarjetaFacturaA } from "../componentes/TarjetaFacturaA";

function VentasYFacturas({ empresa }: { empresa: Empresa }) {
  const sinFactura = useVentasSinFactura(empresa.id);
  const facturas = useFacturasA(empresa.id);
  const [crear, setCrear] = useState(false);
  const ventasSinFactura = sinFactura.data?.pages.flat() ?? [];
  const facturables = ventasSinFactura.filter((v) => !v.anulada);

  return (
    <>
      <section aria-labelledby="titulo-sin-factura" className="flex flex-col gap-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 id="titulo-sin-factura" className="text-lg font-semibold">
            Ventas sin factura
          </h2>
          <Button
            disabled={facturables.length === 0}
            onClick={() => {
              setCrear(true);
            }}
          >
            <Plus aria-hidden />
            Nueva factura A
          </Button>
        </div>
        {sinFactura.isPending ? (
          <Cargando texto="Cargando ventas…" />
        ) : sinFactura.isError ? (
          <Alert variant="destructive">
            <AlertDescription>{mensajeDeError(sinFactura.error)}</AlertDescription>
          </Alert>
        ) : ventasSinFactura.length === 0 ? (
          <p className="rounded-md border p-4 text-center text-sm text-muted-foreground">
            No hay ventas por transferencia sin factura.
          </p>
        ) : (
          <div className="flex flex-col gap-3">
            <TablaVentasEmpresa ventas={ventasSinFactura} testId="ventas-sin-factura" />
            {sinFactura.hasNextPage && (
              <Button
                variant="outline"
                className="self-center"
                disabled={sinFactura.isFetchingNextPage}
                onClick={() => void sinFactura.fetchNextPage()}
              >
                {sinFactura.isFetchingNextPage ? "Cargando…" : "Ver más ventas"}
              </Button>
            )}
          </div>
        )}
      </section>

      <section aria-labelledby="titulo-facturas" className="flex flex-col gap-3">
        <h2 id="titulo-facturas" className="text-lg font-semibold">
          Facturas A
        </h2>
        {facturas.isPending ? (
          <Cargando texto="Cargando facturas…" />
        ) : facturas.isError ? (
          <Alert variant="destructive">
            <AlertDescription>{mensajeDeError(facturas.error)}</AlertDescription>
          </Alert>
        ) : facturas.data.length === 0 ? (
          <p className="rounded-md border p-4 text-center text-sm text-muted-foreground">
            Todavía no hay facturas A de esta empresa.
          </p>
        ) : (
          <div className="flex flex-col gap-4">
            {facturas.data.map((f) => (
              <TarjetaFacturaA key={f.id} factura={f} sinFactura={ventasSinFactura} />
            ))}
          </div>
        )}
      </section>

      {crear && (
        <DialogoCrearFactura
          empresaId={empresa.id}
          razonSocial={empresa.razon_social}
          ventas={ventasSinFactura}
          onCerrar={() => {
            setCrear(false);
          }}
        />
      )}
    </>
  );
}

/**
 * Detalle de una empresa (solo admin): sus datos, las ventas por transferencia sin factura (para
 * armar una factura A con varias) y sus facturas, las sin depositar primero.
 */
export function DetalleEmpresa() {
  const { id } = useParams();
  const empresaId = Number(id);
  const valido = Number.isInteger(empresaId) && empresaId > 0;
  const empresa = useEmpresa(valido ? empresaId : 0);
  const [editar, setEditar] = useState(false);

  return (
    <section className="flex flex-col gap-6">
      <Button asChild variant="ghost" size="sm" className="self-start">
        <Link to="/admin/facturas-a">
          <ArrowLeft aria-hidden />
          Facturas A
        </Link>
      </Button>
      {!valido ? (
        <Alert variant="destructive">
          <AlertDescription>La dirección no corresponde a ninguna empresa.</AlertDescription>
        </Alert>
      ) : empresa.isPending ? (
        <Cargando texto="Cargando la empresa…" />
      ) : empresa.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(empresa.error)}</AlertDescription>
        </Alert>
      ) : empresa.data === null ? (
        <Alert variant="destructive">
          <AlertDescription>No existe esa empresa.</AlertDescription>
        </Alert>
      ) : (
        <>
          <header className="flex flex-wrap items-start justify-between gap-3">
            <div className="flex flex-col gap-1">
              <h1 className="flex flex-wrap items-center gap-2 text-2xl font-semibold">
                {empresa.data.razon_social}
                {!empresa.data.activa && <Badge variant="outline">Desactivada</Badge>}
              </h1>
              <p className="text-sm text-muted-foreground">
                CUIT {formatearCuit(empresa.data.cuit)}
                {empresa.data.telefono && ` · Tel. ${empresa.data.telefono}`}
                {empresa.data.email && ` · ${empresa.data.email}`}
              </p>
              {empresa.data.nota && <p className="text-sm">{empresa.data.nota}</p>}
            </div>
            <Button
              variant="outline"
              onClick={() => {
                setEditar(true);
              }}
            >
              Editar empresa
            </Button>
          </header>
          <VentasYFacturas empresa={empresa.data} />
          {editar && (
            <DialogoEmpresa
              empresa={empresa.data}
              onCerrar={() => {
                setEditar(false);
              }}
            />
          )}
        </>
      )}
    </section>
  );
}
