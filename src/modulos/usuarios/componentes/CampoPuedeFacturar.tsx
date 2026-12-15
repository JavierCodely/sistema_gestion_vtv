import type { Rol } from "@/compartido/tipos";
import { Label } from "@/compartido/ui/label";
import { Switch } from "@/compartido/ui/switch";

/**
 * "Puede facturar" (migración 62): habilita al usuario a entrar y facturar en la app de facturación.
 * Los administradores facturan siempre: para ellos no hay switch, solo se explica.
 */
export function CampoPuedeFacturar({
  id,
  rol,
  valor,
  onCambio,
  deshabilitado = false,
}: {
  id: string;
  rol: Rol;
  valor: boolean;
  onCambio: (valor: boolean) => void;
  deshabilitado?: boolean;
}) {
  const ayuda = `${id}-ayuda`;
  if (rol === "admin") {
    return (
      <div className="rounded-md border p-3" data-testid={`${id}-admin`}>
        <p className="text-sm font-medium">Puede facturar</p>
        <p className="text-xs text-muted-foreground">
          Los administradores siempre pueden facturar en la app de facturación.
        </p>
      </div>
    );
  }
  return (
    <div className="flex items-center justify-between gap-4 rounded-md border p-3">
      <div>
        <Label htmlFor={id}>Puede facturar</Label>
        <p id={ayuda} className="text-xs text-muted-foreground">
          Lo habilita a entrar y facturar en la app de facturación.
        </p>
      </div>
      <Switch
        id={id}
        aria-describedby={ayuda}
        checked={valor}
        disabled={deshabilitado}
        onCheckedChange={onCambio}
      />
    </div>
  );
}
