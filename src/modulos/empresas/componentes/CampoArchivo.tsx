import { useId, useState } from "react";
import { ACEPTA_ARCHIVOS, TEXTO_TIPOS_ARCHIVO, validarArchivo } from "@/compartido/lib/archivos";
import { Input } from "@/compartido/ui/input";
import { Label } from "@/compartido/ui/label";

/**
 * Elegir un archivo (PDF o imagen, hasta 10 MB) para subirlo a Storage. Lo revisa al elegirlo, con
 * las mismas reglas que el bucket: si no sirve lo avisa y avisa `null` (no se sube nada).
 */
export function CampoArchivo({
  etiqueta,
  onCambiar,
  deshabilitado = false,
  error: errorExterno,
}: {
  etiqueta: string;
  onCambiar: (archivo: File | null) => void;
  deshabilitado?: boolean;
  error?: string | undefined;
}) {
  const id = useId();
  const [error, setError] = useState<string | null>(null);
  const mensaje = error ?? errorExterno ?? null;
  return (
    <div className="flex flex-col gap-2">
      <Label htmlFor={id}>{etiqueta}</Label>
      <Input
        id={id}
        type="file"
        accept={ACEPTA_ARCHIVOS}
        disabled={deshabilitado}
        aria-invalid={mensaje ? true : undefined}
        aria-describedby={`${id}-ayuda`}
        onChange={(e) => {
          const archivo = e.target.files?.[0] ?? null;
          const problema = archivo === null ? null : validarArchivo(archivo);
          setError(problema);
          onCambiar(problema === null ? archivo : null);
        }}
      />
      <p
        id={`${id}-ayuda`}
        className={mensaje ? "text-sm text-destructive" : "text-xs text-muted-foreground"}
      >
        {mensaje ?? TEXTO_TIPOS_ARCHIVO}
      </p>
    </div>
  );
}
