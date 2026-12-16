import { Plus } from "lucide-react";
import { useState } from "react";
import { Link, useNavigate } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { formatearCuit } from "@/compartido/lib/cuit";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearFechaHora, formatearMoneda, formatearNumero } from "@/compartido/lib/formato";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/compartido/ui/card";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useResumenEmpresas, type ResumenEmpresa } from "../api/empresas";
import { useLimpiarArchivosSinUso } from "../api/facturas";
import { AvisoVencidas } from "../componentes/AvisoVencidas";
import { DialogoEmpresa } from "../componentes/DialogoEmpresa";

function enlace(empresa: ResumenEmpresa) {
  return `/admin/facturas-a/empresas/${String(empresa.empresa_id)}`;
}

/** Empresa que debe: tarjeta destacada con lo pendiente, las vencidas y las ventas sin factura. */
function TarjetaDeudora({ empresa }: { empresa: ResumenEmpresa }) {
  return (
    <Card
      className="border-amber-500/70"
      data-testid={`empresa-deudora-${String(empresa.empresa_id)}`}
    >
      <CardHeader className="pb-2">
        <CardTitle className="flex flex-wrap items-center gap-2 text-lg">
          <Link to={enlace(empresa)} className="underline-offset-4 hover:underline">
            {empresa.razon_social}
          </Link>
          {!empresa.activa && <Badge variant="outline">Desactivada</Badge>}
        </CardTitle>
        <p className="text-sm text-muted-foreground">CUIT {formatearCuit(empresa.cuit)}</p>
      </CardHeader>
      <CardContent className="flex flex-col gap-3">
        <div>
          <p className="text-xs text-muted-foreground">Pendiente de cobro</p>
          <p className="text-2xl font-bold text-amber-700 tabular-nums dark:text-amber-400">
            {formatearMoneda(empresa.pendientes_total)}
          </p>
          <p className="text-sm">{formatearNumero(empresa.pendientes_cantidad)} ventas</p>
        </div>
        <div className="flex flex-wrap gap-2">
          {empresa.vencidas_cantidad > 0 && (
            <Badge variant="destructive">
              {formatearNumero(empresa.vencidas_cantidad)} con 7 días o más
            </Badge>
          )}
          {empresa.sin_factura_cantidad > 0 && (
            <Badge variant="outline">
              {formatearNumero(empresa.sin_factura_cantidad)} sin factura
            </Badge>
          )}
        </div>
        <Button asChild size="sm" className="self-start">
          <Link to={enlace(empresa)} aria-label={`Ver ${empresa.razon_social}`}>
            Ver ventas y facturas
          </Link>
        </Button>
      </CardContent>
    </Card>
  );
}

/** Empresas al día: lista compacta (la fila entera abre la empresa). */
function TablaAlDia({ empresas }: { empresas: ResumenEmpresa[] }) {
  const navegar = useNavigate();
  return (
    <div className="md:overflow-x-auto md:rounded-md md:border">
      <Table apilada className="text-sm">
        <TableHeader>
          <TableRow>
            <TableHead>Empresa</TableHead>
            <TableHead>CUIT</TableHead>
            <TableHead className="text-right">Cobrado</TableHead>
            <TableHead>Última venta</TableHead>
            <TableHead>Estado</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {empresas.map((e) => (
            <TableRow
              key={e.empresa_id}
              data-testid={`empresa-al-dia-${String(e.empresa_id)}`}
              className="cursor-pointer text-muted-foreground hover:bg-muted/60"
              onClick={(evento) => {
                if ((evento.target as HTMLElement).closest("a, button")) return;
                void navegar(enlace(e));
              }}
            >
              <TableCell data-label="Empresa" className="whitespace-normal text-foreground">
                <Link to={enlace(e)} className="underline-offset-4 hover:underline">
                  {e.razon_social}
                </Link>
              </TableCell>
              <TableCell data-label="CUIT" className="whitespace-nowrap">
                {formatearCuit(e.cuit)}
              </TableCell>
              <TableCell data-label="Cobrado" className="text-right tabular-nums">
                {formatearMoneda(e.cobradas_total)}
              </TableCell>
              <TableCell data-label="Última venta" className="whitespace-nowrap">
                {e.ultima_venta ? formatearFechaHora(e.ultima_venta) : "Sin ventas"}
              </TableCell>
              <TableCell data-label="Estado">
                <div className="flex flex-wrap justify-end gap-1 md:justify-start">
                  {e.activa ? (
                    <Badge variant="secondary">Al día</Badge>
                  ) : (
                    <Badge variant="outline">Desactivada</Badge>
                  )}
                  {e.sin_factura_cantidad > 0 && (
                    <Badge variant="outline">{e.sin_factura_cantidad} sin factura</Badge>
                  )}
                </div>
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  );
}

/**
 * Facturas A (solo admin): las empresas que pagan por transferencia, con lo que deben arriba y
 * destacado (de `resumen_empresas`, ya ordenado por la BD), el aviso de las ventas con 7 días o más
 * sin cobrar y el alta de empresas. Cada empresa abre su detalle (ventas, facturas y depósitos).
 */
export function FacturasA() {
  useLimpiarArchivosSinUso();
  const resumen = useResumenEmpresas();
  const [nueva, setNueva] = useState(false);
  const deudoras = resumen.data?.filter((e) => e.pendientes_cantidad > 0) ?? [];
  const alDia = resumen.data?.filter((e) => e.pendientes_cantidad === 0) ?? [];

  return (
    <section className="flex flex-col gap-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="text-2xl font-semibold">Facturas A</h1>
        <Button
          onClick={() => {
            setNueva(true);
          }}
        >
          <Plus aria-hidden />
          Nueva empresa
        </Button>
      </div>
      <AvisoVencidas />
      {resumen.isPending ? (
        <Cargando texto="Cargando empresas…" />
      ) : resumen.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(resumen.error)}</AlertDescription>
        </Alert>
      ) : resumen.data.length === 0 ? (
        <p className="rounded-md border p-6 text-center text-muted-foreground">
          Todavía no hay empresas. Cargá una con "Nueva empresa" para venderle por transferencia.
        </p>
      ) : (
        <>
          <section aria-labelledby="titulo-deudoras" className="flex flex-col gap-3">
            <h2 id="titulo-deudoras" className="text-lg font-semibold">
              Con transferencias pendientes
            </h2>
            {deudoras.length === 0 ? (
              <p className="text-sm text-muted-foreground">Ninguna empresa debe: todo cobrado.</p>
            ) : (
              <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                {deudoras.map((e) => (
                  <TarjetaDeudora key={e.empresa_id} empresa={e} />
                ))}
              </div>
            )}
          </section>
          {alDia.length > 0 && (
            <section aria-labelledby="titulo-al-dia" className="flex flex-col gap-2">
              <h2 id="titulo-al-dia" className="text-base font-medium text-muted-foreground">
                Al día
              </h2>
              <TablaAlDia empresas={alDia} />
            </section>
          )}
        </>
      )}
      {nueva && (
        <DialogoEmpresa
          empresa={null}
          onCerrar={() => {
            setNueva(false);
          }}
        />
      )}
    </section>
  );
}
