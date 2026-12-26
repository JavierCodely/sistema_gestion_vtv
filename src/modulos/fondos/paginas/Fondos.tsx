import { useState } from "react";
import { useSearchParams } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { SelectorRango } from "@/compartido/componentes/SelectorRango";
import { mesActual, revisarRango } from "@/compartido/lib/rango-fechas";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/compartido/ui/tabs";
import { useSocios } from "../api/socios";
import { PestanaCuenta } from "../componentes/PestanaCuenta";
import { PestanaMixto } from "../componentes/PestanaMixto";
import { TablaFondos } from "../componentes/TablaFondos";
import { TarjetasResumen } from "../componentes/TarjetasResumen";
import {
  CUENTAS,
  fondoDeParametro,
  NOMBRE_FONDO_GENERAL,
  PARAMETRO_FONDO,
  type Fondo,
} from "../lib/fondos";
import {
  esPestana,
  guardarPestana,
  NOMBRE_PESTANA,
  PARAMETRO_PESTANA,
  PESTANAS,
  pestanaInicial,
} from "../lib/pestanas";

/**
 * Fondos (solo admin): el **fondo general** (la caja de cambio y la transferencia de siempre) y un
 * fondo por socio (migración 74), cada uno con efectivo y transferencia. Arriba, los saldos de todos
 * los fondos; tocando uno se ven sus totales del rango, el libro de cada cuenta, los movimientos
 * manuales y los traspasos con el general. Las ventas mixtas (informativas) son de todos los fondos.
 * Todos los montos vienen de la BD (`resumen_fondos`, `v_movimientos_fondos`, `resumen_ventas_mixtas`,
 * `v_ventas_mixtas`). El fondo (`?fondo=`) y la pestaña (`?pestana=`, recordada para la próxima vez)
 * quedan en la URL.
 */
export function Fondos() {
  const [parametros, setParametros] = useSearchParams();
  const pestana = pestanaInicial(parametros.get(PARAMETRO_PESTANA));
  const socios = useSocios();
  const fondoUrl = fondoDeParametro(parametros.get(PARAMETRO_FONDO));
  // Un socio que no existe (URL vieja o escrita a mano) muestra el general.
  const socio = fondoUrl === null ? undefined : socios.data?.find((s) => s.id === fondoUrl);
  const fondo: Fondo = socio ? socio.id : null;
  const nombreSocio = socio?.nombre ?? null;
  const sociosActivos = socios.data?.filter((s) => s.activo) ?? [];
  // Con un socio en la URL, hasta saber quién es no se muestra nada del fondo (ni el general un instante).
  const resolviendoFondo = fondoUrl !== null && socios.isPending;
  const [valorRango, setValorRango] = useState(() => mesActual());
  const { rango, error } = revisarRango(valorRango);

  function elegirFondo(nuevo: Fondo) {
    setParametros(
      (actuales) => {
        const nuevos = new URLSearchParams(actuales);
        if (nuevo === null) nuevos.delete(PARAMETRO_FONDO);
        else nuevos.set(PARAMETRO_FONDO, String(nuevo));
        return nuevos;
      },
      { replace: true },
    );
  }

  function elegirPestana(valor: string) {
    if (!esPestana(valor)) return;
    guardarPestana(valor);
    setParametros(
      (actuales) => {
        const nuevos = new URLSearchParams(actuales);
        nuevos.set(PARAMETRO_PESTANA, valor);
        return nuevos;
      },
      { replace: true },
    );
  }

  return (
    <section className="flex flex-col gap-6">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-2xl font-semibold">Fondos</h1>
          <p className="text-sm text-muted-foreground">
            El fondo general y el de cada socio: saldos actuales; ingresos, egresos y movimientos
            del período elegido.
          </p>
        </div>
        <SelectorRango id="fondos" valor={valorRango} onCambiar={setValorRango} />
      </div>

      {error ? (
        <p role="alert" className="text-sm text-destructive">
          {error}
        </p>
      ) : !rango ? (
        <p className="text-sm text-muted-foreground">Elegí las dos fechas del período.</p>
      ) : null}

      <TablaFondos rango={rango} elegido={fondo} onElegir={elegirFondo} />

      {resolviendoFondo ? (
        <Cargando texto="Cargando el fondo…" />
      ) : (
        <>
          <h2 className="text-xl font-semibold" data-testid="fondo-elegido">
            {nombreSocio ?? NOMBRE_FONDO_GENERAL}
          </h2>
          {rango && <TarjetasResumen rango={rango} fondo={fondo} />}

          <Tabs value={pestana} onValueChange={elegirPestana} className="gap-4">
            <TabsList
              aria-label="Cuentas de Fondos"
              className="w-full flex-wrap group-data-horizontal/tabs:h-auto sm:w-fit"
            >
              {PESTANAS.map((p) => (
                <TabsTrigger key={p} value={p} className="px-3 py-1">
                  {NOMBRE_PESTANA[p]}
                </TabsTrigger>
              ))}
            </TabsList>
            {CUENTAS.map((cuenta) => (
              <TabsContent key={cuenta} value={cuenta}>
                <PestanaCuenta
                  cuenta={cuenta}
                  rango={rango}
                  fondo={fondo}
                  nombreSocio={nombreSocio}
                  socios={sociosActivos}
                />
              </TabsContent>
            ))}
            <TabsContent value="mixto">
              <PestanaMixto rango={rango} />
            </TabsContent>
          </Tabs>
        </>
      )}
    </section>
  );
}
