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
import { cn } from "@/compartido/lib/utils";
import { Switch } from "@/compartido/ui/switch";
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
        <>
          {/* Arriba, cada socio en una tarjeta chica; abajo, una tabla de turnos por socio. */}
          <ul
            aria-label="Lista de socios"
            className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4"
            data-testid="socios-lista"
          >
            {socios.data.map((socio) => (
              <li
                key={socio.id}
                data-testid={`socio-${socio.nombre}`}
                className={cn(
                  "flex items-center gap-3 rounded-md border p-3",
                  !socio.activo && "opacity-70",
                )}
              >
                <div className="min-w-0 flex-1">
                  <Link
                    to={`/admin/fondos?${PARAMETRO_FONDO}=${String(socio.id)}`}
                    className="block truncate font-medium underline-offset-4 hover:underline"
                  >
                    {socio.nombre}
                  </Link>
                  <p className="text-sm text-muted-foreground">
                    Efectivo{" "}
                    <span className="font-medium text-foreground tabular-nums">
                      {formatearMoneda(socio.saldo_efectivo)}
                    </span>
                  </p>
                </div>
                <Switch
                  checked={socio.activo}
                  disabled={actualizar.isPending}
                  aria-label={`Socio ${socio.nombre} activo`}
                  title={socio.activo ? "Activo" : "Desactivado"}
                  onCheckedChange={(activo) => void cambiarActivo(socio, activo)}
                />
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
              </li>
            ))}
          </ul>
          <TurnosPorSocio socios={socios.data} />
        </>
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
