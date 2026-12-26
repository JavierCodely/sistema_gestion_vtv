import { useRef, useState, type KeyboardEvent, type Ref } from "react";
import { formatearCuit } from "@/compartido/lib/cuit";
import { formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import { useCrearEmpresa, type EmpresaEncontrada } from "@/modulos/empresas/api/empresas";
import { FormularioNuevaEmpresa } from "@/modulos/empresas/componentes/FormularioNuevaEmpresa";
import {
  empresaNuevaDesdeBusqueda,
  type DatosEmpresaNueva,
} from "@/modulos/empresas/lib/validaciones";
import { textoPago, type EleccionTransferencia } from "../lib/transferencia";
import { BuscadorEmpresa } from "./BuscadorEmpresa";
import { ListaOpciones } from "./ListaOpciones";

type Etapa = "cliente" | "empresa" | "nueva";

/** Una opción del "¿Ya depositó?": botón de radio grande. */
function OpcionPago({
  marcada,
  pagada,
  onElegir,
  ref,
}: {
  marcada: boolean;
  pagada: boolean;
  onElegir: () => void;
  ref: Ref<HTMLButtonElement>;
}) {
  return (
    <button
      ref={ref}
      type="button"
      role="radio"
      aria-checked={marcada}
      tabIndex={marcada ? 0 : -1}
      onClick={onElegir}
      className={cn(
        "flex-1 rounded-lg border-2 px-4 py-3 text-left text-xl font-semibold outline-none focus-visible:ring-4 focus-visible:ring-ring/40",
        marcada
          ? pagada
            ? "border-primary bg-primary text-primary-foreground"
            : "border-amber-500 bg-amber-100 text-amber-950 dark:bg-amber-950 dark:text-amber-100"
          : "border-border bg-card text-muted-foreground hover:bg-accent",
      )}
    >
      {textoPago(pagada)}
    </button>
  );
}

/**
 * Ventana de la venta por **Transferencia** bancaria (migración 64): quién paga.
 * 1. "Consumidor final" (tecla 1): paga en el momento → sigue a la confirmación.
 * 2. "Factura A (empresa)" (tecla 2): buscador de empresa obligatorio (2 letras → ↓ → Enter) y
 *    "¿Ya depositó?": **Pendiente de cobro** viene marcado (el caso de todos los días) y se cambia
 *    con Alt+P, con Tab + flechas (el foco pasa a la opción marcada) o con un clic. Elegir la
 *    empresa con Enter ya sigue a la confirmación, que muestra la empresa y si quedó pagada o
 *    pendiente en grande. Con el foco en una opción de "¿Ya depositó?", Enter también sigue con la
 *    empresa elegida (o avisa que falta elegirla).
 * Si la patente ya pagó por transferencia con una empresa (`empresa_de_patente`), la ventana abre
 * en "Factura A" con esa empresa elegida ("Última empresa de esta patente"): con el buscador vacío,
 * Enter sigue con ella; escribir busca otra, y con algo escrito Enter solo elige la marcada.
 * La propuesta puede llegar después de abrir la ventana (se lee en segundo plano): si todavía no
 * se eligió ninguna empresa, se toma apenas llega. Esc vuelve al paso anterior (de la empresa a quién paga; de ahí, al medio).
 * Si la empresa no está cargada, "Nueva empresa" (Alt+N) pide razón social y CUIT (con lo escrito
 * en el buscador) y la crea (`crear_empresa`, migración 70; cajero o admin): queda elegida como
 * "Empresa nueva" y Enter sigue con ella. Esc desde ahí vuelve al buscador; mientras se guarda, la
 * ventana no se cierra.
 */
export function DialogoTransferencia({
  precio,
  propuesta,
  avisoPropuesta,
  inicial,
  onConfirmar,
  onVolver,
}: {
  precio: number;
  /** La empresa de la última transferencia de la patente (null si no tiene). */
  propuesta: EmpresaEncontrada | null;
  /** Si no se pudo leer la empresa de la patente (la venta sigue igual). */
  avisoPropuesta: string | null;
  /** Lo elegido antes (al volver desde la confirmación). */
  inicial: EleccionTransferencia | null;
  onConfirmar: (eleccion: EleccionTransferencia) => void;
  onVolver: () => void;
}) {
  const empresaInicial = inicial?.empresa ?? propuesta;
  const [etapa, setEtapa] = useState<Etapa>(
    inicial?.cliente.cliente === "consumidor_final"
      ? "cliente"
      : empresaInicial !== null
        ? "empresa"
        : "cliente",
  );
  const [empresa, setEmpresa] = useState<EmpresaEncontrada | null>(empresaInicial);
  // La propuesta se lee en segundo plano: si llega con la ventana abierta y todavía no hay empresa
  // elegida, se toma (ajuste de estado durante el render, sin efecto).
  const [propuestaVista, setPropuestaVista] = useState(propuesta);
  if (propuesta !== propuestaVista) {
    setPropuestaVista(propuesta);
    if (empresa === null && propuesta !== null) setEmpresa(propuesta);
  }
  const [pagada, setPagada] = useState(
    inicial?.cliente.cliente === "empresa" ? inicial.cliente.pagada : false,
  );
  const [aviso, setAviso] = useState<string | null>(null);
  const [inicialNueva, setInicialNueva] = useState({ razonSocial: "", cuit: "" });
  const [nuevaId, setNuevaId] = useState<number | null>(null);
  const crearEmpresa = useCrearEmpresa();
  const opcionPendiente = useRef<HTMLButtonElement>(null);
  const opcionPagada = useRef<HTMLButtonElement>(null);

  function confirmarEmpresa(elegida: EmpresaEncontrada | null) {
    if (elegida === null) {
      setAviso("Elegí la empresa que paga: escribí 2 letras, ↓ para marcarla y Enter.");
      return;
    }
    setEmpresa(elegida);
    onConfirmar({
      cliente: { cliente: "empresa", empresaId: elegida.id, pagada },
      empresa: elegida,
    });
  }

  async function guardarNueva(datos: DatosEmpresaNueva): Promise<EmpresaEncontrada> {
    const creada = await crearEmpresa.mutateAsync(datos);
    setEmpresa(creada);
    setNuevaId(creada.id);
    setAviso(null);
    setEtapa("empresa");
    return creada;
  }

  function volver() {
    if (crearEmpresa.isPending) return;
    if (etapa === "nueva") {
      setEtapa("empresa");
    } else if (etapa === "empresa") {
      setAviso(null);
      setEtapa("cliente");
    } else {
      onVolver();
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierta) => {
        // La X o un clic afuera: vuelve al medio de pago.
        // No mientras se guarda una empresa nueva.
        if (!abierta && !crearEmpresa.isPending) onVolver();
      }}
    >
      <DialogContent
        className="sm:max-w-3xl"
        data-testid="dialogo-transferencia"
        // El foco lo toma la lista o el buscador.
        onOpenAutoFocus={(e) => {
          e.preventDefault();
        }}
        onEscapeKeyDown={(e) => {
          // Esc vuelve un paso (de la empresa a quién paga), no cierra la ventana de una.
          e.preventDefault();
          volver();
        }}
        onKeyDown={(e: KeyboardEvent<HTMLDivElement>) => {
          if (etapa === "empresa" && e.altKey && e.key.toLowerCase() === "p") {
            e.preventDefault();
            setPagada((p) => !p);
          }
        }}
      >
        <DialogHeader>
          <DialogTitle className="text-2xl md:text-3xl">
            Transferencia · {formatearMoneda(precio)}
          </DialogTitle>
          <DialogDescription className="text-base">
            {etapa === "cliente"
              ? "¿Quién paga la transferencia bancaria?"
              : etapa === "nueva"
                ? "Nueva empresa: razón social y CUIT. El administrador completa el resto."
                : "Factura A: elegí la empresa y si ya depositó."}
          </DialogDescription>
        </DialogHeader>

        {etapa === "cliente" ? (
          <ListaOpciones
            key="cliente"
            titulo="¿Quién paga?"
            opciones={[
              {
                valor: "consumidor_final" as const,
                etiqueta: "Consumidor final",
                detalle: "Paga en el momento",
              },
              { valor: "empresa" as const, etiqueta: "Factura A (empresa)" },
            ]}
            inicial={inicial?.cliente.cliente ?? (empresaInicial ? "empresa" : undefined)}
            onElegir={(valor) => {
              if (valor === "consumidor_final") {
                onConfirmar({ cliente: { cliente: "consumidor_final" }, empresa: null });
              } else {
                setEtapa("empresa");
              }
            }}
          />
        ) : etapa === "nueva" ? (
          <FormularioNuevaEmpresa
            inicial={inicialNueva}
            guardando={crearEmpresa.isPending}
            onGuardar={guardarNueva}
            onCancelar={volver}
          />
        ) : (
          <div className="flex flex-col gap-4">
            {empresa && (
              <div
                className="rounded-lg border-2 border-primary p-4"
                data-testid="empresa-elegida"
                aria-live="polite"
              >
                <p className="text-base text-muted-foreground">
                  {nuevaId === empresa.id
                    ? "Empresa nueva (recién cargada)"
                    : propuesta?.id === empresa.id
                      ? "Última empresa de esta patente"
                      : "Empresa elegida"}
                </p>
                <p className="text-2xl font-bold">{empresa.razon_social}</p>
                <p className="text-lg tabular-nums">CUIT {formatearCuit(empresa.cuit)}</p>
                <p className="text-sm text-muted-foreground">
                  Enter para seguir con esta empresa · escribí para buscar otra.
                </p>
              </div>
            )}
            {avisoPropuesta && <p className="text-base text-destructive">{avisoPropuesta}</p>}
            <BuscadorEmpresa
              onElegir={(elegida) => {
                setAviso(null);
                confirmarEmpresa(elegida);
              }}
              onSeguir={() => {
                confirmarEmpresa(empresa);
              }}
              onNueva={(texto) => {
                setAviso(null);
                setInicialNueva(empresaNuevaDesdeBusqueda(texto));
                setEtapa("nueva");
              }}
            />
            {aviso && (
              <p role="alert" className="text-xl font-semibold text-destructive">
                {aviso}
              </p>
            )}
            <div className="flex flex-col gap-2">
              <p id="transferencia-pago" className="text-xl font-semibold">
                ¿Ya depositó?
              </p>
              <div
                role="radiogroup"
                aria-labelledby="transferencia-pago"
                className="flex flex-col gap-2 sm:flex-row"
                onKeyDown={(e) => {
                  if (e.key === "Enter") {
                    // Con el foco en una opción (tocada con el clic, o con Tab), Enter sigue con la
                    // empresa elegida, igual que desde el buscador; sin empresa, avisa que falta.
                    // Espacio sigue marcando la opción.
                    e.preventDefault();
                    confirmarEmpresa(empresa);
                  } else if (["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown"].includes(e.key)) {
                    e.preventDefault();
                    // Radio accesible: la flecha marca la otra opción y el foco va con ella.
                    const siguiente = !pagada;
                    setPagada(siguiente);
                    (siguiente ? opcionPagada : opcionPendiente).current?.focus();
                  }
                }}
              >
                <OpcionPago
                  ref={opcionPendiente}
                  pagada={false}
                  marcada={!pagada}
                  onElegir={() => {
                    setPagada(false);
                  }}
                />
                <OpcionPago
                  ref={opcionPagada}
                  pagada
                  marcada={pagada}
                  onElegir={() => {
                    setPagada(true);
                  }}
                />
              </div>
              <p className="text-base text-muted-foreground">
                Alt+P cambia entre pendiente y pagado · Enter para seguir · Esc para volver
              </p>
            </div>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
