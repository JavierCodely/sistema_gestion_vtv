import { Pencil, Plus } from "lucide-react";
import { useState } from "react";
import { Link } from "react-router";
import { toast } from "sonner";
import { Cargando } from "@/compartido/componentes/Cargando";
import { DialogoNombre } from "@/compartido/componentes/DialogoNombre";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Button } from "@/compartido/ui/button";
import { Switch } from "@/compartido/ui/switch";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import {
  MENSAJES_ERROR_SOCIO,
  useActualizarSocio,
  useCrearSocio,
  useSocios,
  type Socio,
} from "../api/socios";
import { TurnosPorSocio } from "../componentes/TurnosPorSocio";
import { PARAMETRO_FONDO } from "../lib/fondos";

/**
 * Socios (solo admin, migración 74): al abrir una caja se elige el socio y toda la plata del turno va
 * a su fondo (Fondos). Un socio no se borra: se desactiva (deja de aparecer al abrir cajas; su fondo
 * y su historia siguen en Fondos).
 */
/** Celdas compactas: la lista entra al lado de la tabla de turnos. */
const CELDA = "px-1 py-1.5 text-[11px] leading-tight";

export function Socios() {
  const socios = useSocios();
  const crear = useCrearSocio();
  const actualizar = useActualizarSocio();
  const [nuevoAbierto, setNuevoAbierto] = useState(false);
  const [editando, setEditando] = useState<Socio | null>(null);

  async function cambiarActivo(socio: Socio, activo: boolean) {
    try {
      await actualizar.mutateAsync({ id: socio.id, cambios: { activo } });
      toast.success(`Socio “${socio.nombre}” ${activo ? "activado" : "desactivado"}`);
    } catch (e) {
      toast.error(mensajeDeError(e));
    }
  }

  return (
    <section className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <h1 className="text-2xl font-semibold">Socios</h1>
          <p className="text-sm text-muted-foreground">
            Al abrir una caja se elige el socio: el efectivo inicial sale de su efectivo y todo lo
            del turno (ventas, gastos, cierre) va a su fondo. Un socio desactivado no abre cajas.
          </p>
        </div>
        <Button
          onClick={() => {
            setNuevoAbierto(true);
          }}
        >
          <Plus aria-hidden />
          Nuevo socio
        </Button>
      </div>

      {socios.isPending ? (
        <Cargando texto="Cargando socios…" />
      ) : socios.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(socios.error)}</AlertDescription>
        </Alert>
      ) : socios.data.length === 0 ? (
        <p className="rounded-md border p-6 text-center text-muted-foreground">
          Todavía no hay socios. Creá el primero con “Nuevo socio”: sin socios no se pueden abrir
          cajas.
        </p>
      ) : (
        // En pantallas anchas, la lista de socios (angosta) y sus turnos, uno al lado del otro.
        <div className="grid gap-6 xl:grid-cols-[minmax(0,15rem)_minmax(0,1fr)] xl:items-start">
          <section aria-labelledby="titulo-lista-socios" className="flex flex-col gap-3">
            <h2 id="titulo-lista-socios" className="text-lg font-semibold">
              Lista
            </h2>
            <div className="md:overflow-x-auto md:rounded-md md:border" data-testid="socios-tabla">
              <Table apilada>
                <TableHeader>
                  <TableRow>
                    <TableHead className={CELDA}>Nombre</TableHead>
                    <TableHead className={`${CELDA} text-right`}>Efectivo</TableHead>
                    <TableHead className={CELDA}>Activo</TableHead>
                    <TableHead className={CELDA}>
                      <span className="sr-only">Acciones</span>
                    </TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {socios.data.map((socio) => (
                    <TableRow key={socio.id} data-testid={`socio-${socio.nombre}`}>
                      <TableCell
                        data-label="Nombre"
                        className={`${CELDA} font-medium whitespace-normal`}
                      >
                        <Link
                          to={`/admin/fondos?${PARAMETRO_FONDO}=${String(socio.id)}`}
                          className="underline-offset-4 hover:underline"
                        >
                          {socio.nombre}
                        </Link>
                      </TableCell>
                      <TableCell
                        data-label="Efectivo"
                        className={`${CELDA} text-right tabular-nums`}
                      >
                        {formatearMoneda(socio.saldo_efectivo)}
                      </TableCell>
                      <TableCell data-label="Activo" className={CELDA}>
                        <Switch
                          checked={socio.activo}
                          disabled={actualizar.isPending}
                          aria-label={`Socio ${socio.nombre} activo`}
                          onCheckedChange={(activo) => void cambiarActivo(socio, activo)}
                        />
                      </TableCell>
                      <TableCell data-acciones="" className={`${CELDA} text-right`}>
                        <Button
                          variant="ghost"
                          size="icon"
                          aria-label={`Editar ${socio.nombre}`}
                          title="Editar"
                          onClick={() => {
                            setEditando(socio);
                          }}
                        >
                          <Pencil aria-hidden />
                        </Button>
                      </TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            </div>
          </section>
          <TurnosPorSocio socios={socios.data} />
        </div>
      )}

      {nuevoAbierto && (
        <DialogoNombre
          titulo="Nuevo socio"
          descripcion="Nombre y apellido, o como lo identifiquen. Después cargale el efectivo en Fondos."
          textoBoton="Crear socio"
          mensajesError={MENSAJES_ERROR_SOCIO}
          onGuardar={async (nombre) => {
            const socio = await crear.mutateAsync(nombre);
            toast.success(`Socio “${socio.nombre}” creado`);
          }}
          onCerrar={() => {
            setNuevoAbierto(false);
          }}
        />
      )}
      {editando && (
        <DialogoNombre
          titulo="Editar socio"
          valorInicial={editando.nombre}
          textoBoton="Guardar"
          mensajesError={MENSAJES_ERROR_SOCIO}
          onGuardar={async (nombre) => {
            await actualizar.mutateAsync({ id: editando.id, cambios: { nombre } });
            toast.success("Cambios guardados");
          }}
          onCerrar={() => {
            setEditando(null);
          }}
        />
      )}
    </section>
  );
}
