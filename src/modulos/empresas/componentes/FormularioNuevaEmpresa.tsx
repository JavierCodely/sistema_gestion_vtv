import { useState, type SubmitEvent } from "react";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Button } from "@/compartido/ui/button";
import { Input } from "@/compartido/ui/input";
import { MENSAJES_ERROR_EMPRESA, type EmpresaEncontrada } from "../api/empresas";
import {
  LARGO_MAXIMO_RAZON_SOCIAL,
  validarEmpresaNueva,
  type DatosEmpresaNueva,
} from "../lib/validaciones";

/**
 * Empresa nueva desde la caja (migración 70; cajero o admin): solo razón social y CUIT, con las
 * mismas reglas que la BD (`crear_empresa`). Teléfono, email y nota los completa el admin en
 * Facturas A. Enter guarda (una sola vez aunque se apriete dos veces); el error de la BD (CUIT o
 * razón social ya cargados, con el nombre de la que existe) se muestra acá. Esc lo maneja la ventana
 * que lo contiene (vuelve al buscador).
 */
export function FormularioNuevaEmpresa({
  inicial,
  guardando,
  onGuardar,
  onCancelar,
}: {
  /** Lo escrito en el buscador (`empresaNuevaDesdeBusqueda`). */
  inicial: { razonSocial: string; cuit: string };
  guardando: boolean;
  /** Crea la empresa; si la BD la rechaza, lanza el error y el formulario lo muestra. */
  onGuardar: (datos: DatosEmpresaNueva) => Promise<EmpresaEncontrada>;
  onCancelar: () => void;
}) {
  const [razonSocial, setRazonSocial] = useState(inicial.razonSocial);
  const [cuit, setCuit] = useState(inicial.cuit);
  const [errores, setErrores] = useState<{ razonSocial?: string; cuit?: string }>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();
  // El foco va al primer campo que falta: si se buscó por razón social, al CUIT.
  const enfocarCuit = inicial.razonSocial !== "" && inicial.cuit === "";

  async function enviar() {
    const resultado = validarEmpresaNueva({ razonSocial, cuit });
    setErrores(resultado.errores ?? {});
    if (!resultado.datos) return;
    setErrorServidor(null);
    try {
      await onGuardar(resultado.datos);
    } catch (e) {
      setErrorServidor(mensajeDeError(e, MENSAJES_ERROR_EMPRESA));
    }
  }

  return (
    <form
      className="flex flex-col gap-4"
      data-testid="nueva-empresa"
      noValidate
      onSubmit={(e: SubmitEvent<HTMLFormElement>) => {
        e.preventDefault();
        void unaVez(enviar);
      }}
    >
      <Campo id="nueva-empresa-razon-social" etiqueta="Razón social" error={errores.razonSocial}>
        <Input
          id="nueva-empresa-razon-social"
          autoComplete="off"
          spellCheck={false}
          autoFocus={!enfocarCuit}
          maxLength={LARGO_MAXIMO_RAZON_SOCIAL}
          placeholder="Ej. Transportes del Sur SA"
          className="h-14 text-2xl font-semibold"
          value={razonSocial}
          onChange={(e) => {
            setRazonSocial(e.target.value);
          }}
          {...propsError("nueva-empresa-razon-social", errores.razonSocial)}
        />
      </Campo>
      <Campo id="nueva-empresa-cuit" etiqueta="CUIT" error={errores.cuit}>
        <Input
          id="nueva-empresa-cuit"
          autoComplete="off"
          inputMode="numeric"
          autoFocus={enfocarCuit}
          maxLength={20}
          placeholder="30-71234567-8"
          className="h-14 text-2xl font-semibold tabular-nums"
          value={cuit}
          onChange={(e) => {
            setCuit(e.target.value);
          }}
          {...propsError("nueva-empresa-cuit", errores.cuit)}
        />
      </Campo>
      <ErrorFormulario mensaje={errorServidor} />
      <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
        <Button type="button" variant="outline" disabled={guardando} onClick={onCancelar}>
          Volver al buscador (Esc)
        </Button>
        <Button type="submit" size="lg" disabled={guardando}>
          {guardando ? "Guardando…" : "Guardar empresa (Enter)"}
        </Button>
      </div>
    </form>
  );
}
