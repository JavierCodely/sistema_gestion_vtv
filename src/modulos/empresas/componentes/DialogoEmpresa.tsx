import { useState, type SubmitEvent } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { formatearCuit } from "@/compartido/lib/cuit";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { LARGO_MAXIMO_NOTA } from "@/compartido/lib/validaciones";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import { Input } from "@/compartido/ui/input";
import { Label } from "@/compartido/ui/label";
import { Switch } from "@/compartido/ui/switch";
import { MENSAJES_ERROR_EMPRESA, useGuardarEmpresa, type Empresa } from "../api/empresas";
import {
  LARGO_MAXIMO_EMAIL_EMPRESA,
  LARGO_MAXIMO_RAZON_SOCIAL,
  LARGO_MAXIMO_TELEFONO,
  validarEmpresa,
  type ErroresEmpresa,
  type FormularioEmpresa,
} from "../lib/validaciones";

/**
 * Alta o edición de una empresa (solo admin; escribe directo en `empresas` con grants por columna).
 * Razón social y CUIT obligatorios (el CUIT se controla igual que la BD); teléfono, email y nota
 * opcionales. Una empresa desactivada no aparece en el buscador de la caja.
 */
export function DialogoEmpresa({
  empresa,
  onCerrar,
}: {
  /** null = alta. */
  empresa: Empresa | null;
  onCerrar: () => void;
}) {
  const guardar = useGuardarEmpresa();
  const [formulario, setFormulario] = useState<FormularioEmpresa>(() => ({
    razonSocial: empresa?.razon_social ?? "",
    cuit: empresa ? formatearCuit(empresa.cuit) : "",
    telefono: empresa?.telefono ?? "",
    email: empresa?.email ?? "",
    nota: empresa?.nota ?? "",
    activa: empresa?.activa ?? true,
  }));
  const [errores, setErrores] = useState<ErroresEmpresa>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();

  function cambiar<K extends keyof FormularioEmpresa>(campo: K, valor: FormularioEmpresa[K]) {
    setFormulario((f) => ({ ...f, [campo]: valor }));
  }

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const resultado = validarEmpresa(formulario);
    setErrores(resultado.errores ?? {});
    if (!resultado.datos) return;
    setErrorServidor(null);
    try {
      const guardada = await guardar.mutateAsync({
        id: empresa?.id ?? null,
        datos: resultado.datos,
      });
      toast.success(
        empresa
          ? `Empresa “${guardada.razon_social}” guardada.`
          : `Empresa “${guardada.razon_social}” creada.`,
      );
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e, MENSAJES_ERROR_EMPRESA));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !guardar.isPending) onCerrar();
      }}
    >
      <DialogContent className="sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>{empresa ? "Editar empresa" : "Nueva empresa"}</DialogTitle>
          <DialogDescription>
            Las empresas pagan por transferencia y reciben factura A.
          </DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(() => enviar(e));
          }}
        >
          <Campo id="empresa-razon-social" etiqueta="Razón social" error={errores.razonSocial}>
            <Input
              id="empresa-razon-social"
              autoComplete="off"
              autoFocus
              maxLength={LARGO_MAXIMO_RAZON_SOCIAL}
              value={formulario.razonSocial}
              onChange={(e) => {
                cambiar("razonSocial", e.target.value);
              }}
              {...propsError("empresa-razon-social", errores.razonSocial)}
            />
          </Campo>
          <Campo id="empresa-cuit" etiqueta="CUIT" error={errores.cuit}>
            <Input
              id="empresa-cuit"
              autoComplete="off"
              inputMode="numeric"
              placeholder="30-71234567-8"
              maxLength={20}
              value={formulario.cuit}
              onChange={(e) => {
                cambiar("cuit", e.target.value);
              }}
              {...propsError("empresa-cuit", errores.cuit)}
            />
          </Campo>
          <div className="grid gap-4 sm:grid-cols-2">
            <Campo id="empresa-telefono" etiqueta="Teléfono (opcional)" error={errores.telefono}>
              <Input
                id="empresa-telefono"
                type="tel"
                autoComplete="off"
                maxLength={LARGO_MAXIMO_TELEFONO}
                value={formulario.telefono}
                onChange={(e) => {
                  cambiar("telefono", e.target.value);
                }}
                {...propsError("empresa-telefono", errores.telefono)}
              />
            </Campo>
            <Campo id="empresa-email" etiqueta="Email (opcional)" error={errores.email}>
              <Input
                id="empresa-email"
                type="email"
                autoComplete="off"
                maxLength={LARGO_MAXIMO_EMAIL_EMPRESA}
                value={formulario.email}
                onChange={(e) => {
                  cambiar("email", e.target.value);
                }}
                {...propsError("empresa-email", errores.email)}
              />
            </Campo>
          </div>
          <Campo id="empresa-nota" etiqueta="Nota (opcional)" error={errores.nota}>
            <Input
              id="empresa-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={formulario.nota}
              onChange={(e) => {
                cambiar("nota", e.target.value);
              }}
              {...propsError("empresa-nota", errores.nota)}
            />
          </Campo>
          <div className="flex items-center justify-between gap-4 rounded-md border p-3">
            <Label htmlFor="empresa-activa">Activa (aparece en la caja)</Label>
            <Switch
              id="empresa-activa"
              checked={formulario.activa}
              onCheckedChange={(activa) => {
                cambiar("activa", activa);
              }}
            />
          </div>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={guardar.isPending}>
              {guardar.isPending ? "Guardando…" : "Guardar"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
