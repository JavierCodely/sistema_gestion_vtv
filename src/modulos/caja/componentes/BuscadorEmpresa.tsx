import { useEffect, useId, useState, type KeyboardEvent } from "react";
import { formatearCuit } from "@/compartido/lib/cuit";
import { mensajeDeError } from "@/compartido/lib/errores";
import { cn } from "@/compartido/lib/utils";
import { Button } from "@/compartido/ui/button";
import { Input } from "@/compartido/ui/input";
import { Label } from "@/compartido/ui/label";
import {
  MINIMO_BUSQUEDA_EMPRESA,
  useBuscarEmpresas,
  type EmpresaEncontrada,
} from "@/modulos/empresas/api/empresas";

/** Espera entre la última tecla y la búsqueda (no se consulta por cada letra). */
export const ESPERA_BUSQUEDA_EMPRESA_MS = 200;

/** Valor que se busca recién cuando se deja de escribir un momento. */
function useDemorado(valor: string, ms: number): string {
  const [demorado, setDemorado] = useState(valor);
  useEffect(() => {
    const espera = setTimeout(() => {
      setDemorado(valor);
    }, ms);
    return () => {
      clearTimeout(espera);
    };
  }, [valor, ms]);
  return demorado;
}

/** Aviso de Enter con texto escrito y ninguna empresa marcada. */
export const AVISO_MARCAR_EMPRESA = "Marcá la empresa con ↓ y apretá Enter.";

/**
 * Buscador de empresas de la caja (combobox accesible): con 2 letras o números aparece la lista de
 * `buscar_empresas` (razón social y CUIT). ↓ / ↑ recorren y Enter elige la marcada. Con el campo
 * vacío, Enter sigue con la empresa ya elegida (`onSeguir`); con algo escrito y nada marcado, avisa
 * que hay que marcarla (nunca sigue con otra empresa que la buscada). Solo se ofrecen resultados de
 * lo que está escrito ahora: mientras llega la búsqueda nueva, los de la anterior no se muestran ni
 * se pueden elegir. Toma el foco al aparecer. Esc lo maneja la ventana que lo contiene.
 * "Nueva empresa" (o Alt+N) pide cargar una empresa que no está, con lo escrito como punto de
 * partida (`crear_empresa`, migración 70: cajero o admin).
 */
export function BuscadorEmpresa({
  onElegir,
  onSeguir,
  onNueva,
}: {
  onElegir: (empresa: EmpresaEncontrada) => void;
  /** Enter con el campo vacío (ej. para seguir con la empresa propuesta). */
  onSeguir: () => void;
  /** "Nueva empresa" / Alt+N: recibe lo escrito en el buscador. */
  onNueva: (texto: string) => void;
}) {
  const id = useId();
  const idLista = `${id}-lista`;
  const [texto, setTexto] = useState("");
  const [marcada, setMarcada] = useState(-1);
  const [avisoMarcar, setAvisoMarcar] = useState(false);
  const escrito = texto.trim();
  const buscado = useDemorado(escrito, ESPERA_BUSQUEDA_EMPRESA_MS);
  const busqueda = useBuscarEmpresas(buscado);
  const corto = escrito.length < MINIMO_BUSQUEDA_EMPRESA;
  // Solo los resultados de lo que está escrito ahora: los de una búsqueda anterior no se ofrecen.
  const alDia = buscado === escrito;
  const resultados = corto || !alDia ? [] : (busqueda.data ?? []);
  const abierta = !corto && resultados.length > 0;
  const marcadaValida = marcada >= 0 && marcada < resultados.length ? marcada : -1;

  function manejar(evento: KeyboardEvent<HTMLInputElement>) {
    if (evento.altKey && evento.key.toLowerCase() === "n") {
      evento.preventDefault();
      onNueva(escrito);
    } else if (evento.key === "ArrowDown") {
      evento.preventDefault();
      setAvisoMarcar(false);
      // Sin resultados todavía (la búsqueda está en camino), queda marcada la primera que llegue.
      setMarcada((i) => (resultados.length > 0 ? (i + 1) % resultados.length : 0));
    } else if (evento.key === "ArrowUp") {
      evento.preventDefault();
      if (resultados.length > 0) {
        setMarcada((i) => (i <= 0 ? resultados.length - 1 : i - 1));
      }
    } else if (evento.key === "Enter") {
      evento.preventDefault();
      const empresa = resultados[marcadaValida];
      if (empresa) onElegir(empresa);
      else if (escrito === "") onSeguir();
      else setAvisoMarcar(true);
    }
  }

  let estado: string | null = null;
  if (escrito !== "" && corto) {
    estado = `Escribí al menos ${String(MINIMO_BUSQUEDA_EMPRESA)} letras o números.`;
  } else if (!corto && alDia && busqueda.isError) {
    estado = mensajeDeError(busqueda.error);
  } else if (!corto && alDia && !busqueda.isFetching && busqueda.isSuccess && !abierta) {
    estado = `No hay empresas activas con “${escrito}”. Si es nueva, cargala con “Nueva empresa” (Alt+N).`;
  } else if (avisoMarcar) {
    estado = AVISO_MARCAR_EMPRESA;
  } else if (!corto && !abierta) {
    estado = "Buscando…";
  }

  return (
    <div className="flex flex-col gap-2">
      <Label htmlFor={`${id}-buscar`} className="text-xl font-semibold">
        Buscar empresa (razón social o CUIT)
      </Label>
      <Input
        id={`${id}-buscar`}
        role="combobox"
        aria-expanded={abierta}
        aria-controls={idLista}
        aria-autocomplete="list"
        aria-activedescendant={
          abierta && marcadaValida >= 0 ? `${idLista}-${String(marcadaValida)}` : undefined
        }
        aria-describedby={`${id}-estado`}
        autoComplete="off"
        spellCheck={false}
        autoFocus
        maxLength={200}
        placeholder="Ej. Trans"
        className="h-16 text-2xl font-semibold md:h-18 md:text-3xl"
        value={texto}
        onChange={(e) => {
          setTexto(e.target.value);
          setMarcada(-1);
          setAvisoMarcar(false);
        }}
        onKeyDown={manejar}
      />
      <p
        id={`${id}-estado`}
        aria-live="polite"
        className={cn(
          "min-h-6 text-base",
          estado === AVISO_MARCAR_EMPRESA
            ? "text-xl font-semibold text-destructive"
            : "text-muted-foreground",
        )}
      >
        {estado ?? (abierta ? "↓ ↑ para marcar · Enter para elegir" : "")}
      </p>
      <ul
        id={idLista}
        role="listbox"
        aria-label="Empresas encontradas"
        hidden={!abierta}
        className="flex max-h-72 flex-col gap-2 overflow-y-auto"
      >
        {resultados.map((empresa, indice) => (
          <li
            key={empresa.id}
            id={`${idLista}-${String(indice)}`}
            role="option"
            aria-selected={indice === marcadaValida}
            onMouseDown={(e) => {
              // Que el input no pierda el foco antes del clic.
              e.preventDefault();
            }}
            onClick={() => {
              onElegir(empresa);
            }}
            className={cn(
              "flex cursor-pointer flex-wrap items-baseline justify-between gap-x-4 rounded-lg border-2 px-4 py-3 text-xl",
              indice === marcadaValida
                ? "border-primary bg-primary text-primary-foreground"
                : "border-border bg-card hover:bg-accent",
            )}
          >
            <span className="font-semibold">{empresa.razon_social}</span>
            <span className="tabular-nums">CUIT {formatearCuit(empresa.cuit)}</span>
          </li>
        ))}
      </ul>
      <Button
        type="button"
        variant="outline"
        size="lg"
        className="self-start text-base"
        // Fuera del Tab: del buscador, Tab sigue yendo a "¿Ya depositó?". Con teclado, Alt+N.
        tabIndex={-1}
        onMouseDown={(e) => {
          // Que el input no pierda el foco antes del clic.
          e.preventDefault();
        }}
        onClick={() => {
          onNueva(escrito);
        }}
      >
        Nueva empresa (Alt+N)
      </Button>
    </div>
  );
}
