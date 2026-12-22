import { useQueryClient } from "@tanstack/react-query";
import { useCallback, useEffect, useState } from "react";
import { REALTIME_SUBSCRIBE_STATES } from "@supabase/supabase-js";
import { supabase } from "@/compartido/lib/supabase";
import { claves } from "./consultas";

/** Estado de la conexión en vivo: se muestra arriba de la pantalla de Ventas del admin. */
export type EstadoEnVivo = "conectando" | "en-vivo" | "sin-conexion";

/**
 * Tablas publicadas en Realtime (migración 35). La RLS y los grants por columna de cada usuario
 * filtran lo que llega; acá los eventos solo avisan que hay que volver a consultar: los totales
 * siempre salen de las vistas y RPC, nunca del contenido del evento. Cuando la app `Facturacion/`
 * factura una venta o emite su nota de crédito, actualiza la fila de `ventas` y llega como evento.
 */
const TABLAS = ["ventas", "venta_pagos", "gastos", "turnos"] as const;

/**
 * Una venta genera varios eventos seguidos (la venta, sus pagos, a veces una alerta): se agrupan
 * para volver a consultar una sola vez.
 */
export const ESPERA_AGRUPAR_MS = 400;

let siguienteCanal = 0;

/**
 * Mantiene al día, en vivo, los turnos (lista, abiertos, totales, resumen), las ventas de cada turno
 * (con el estado de su factura), sus gastos y el efectivo del cajón. Lo usan `/admin/ventas`, el
 * detalle de un turno y la caja (`/caja`): así la columna "Factura" cambia sola cuando la app
 * `Facturacion/` factura o emite la nota de crédito mientras se mira la lista. El cajero recibe solo
 * lo que su RLS le deja leer (ventas, pagos y gastos de los turnos abiertos; de `turnos`, nada).
 * Ante una reconexión vuelve a consultar todo (pudo perderse algún evento).
 * Devuelve el estado de la conexión y `actualizar` para refrescar a mano.
 */
export function useVentasEnVivo(): { estado: EstadoEnVivo; actualizar: () => void } {
  const queryClient = useQueryClient();
  const [estado, setEstado] = useState<EstadoEnVivo>("conectando");

  const actualizar = useCallback(() => {
    void queryClient.invalidateQueries({ queryKey: ["turnos"] });
    // Prefijo de `clavesCaja.ventasDeTurno(id)`: las ventas de todos los turnos.
    void queryClient.invalidateQueries({ queryKey: ["caja", "ventas"] });
    // Prefijo de `clavesGastos.deTurno(id)`: los gastos de cada turno (detalle del admin).
    void queryClient.invalidateQueries({ queryKey: ["gastos", "turno"] });
    // Prefijo de `claves.efectivoEnCaja(id)`: el efectivo del cajón (la caja lo muestra).
    void queryClient.invalidateQueries({ queryKey: ["caja", "efectivo"] });
    // Si la facturación pasó a producción, las facturas dejan de ser de prueba.
    void queryClient.invalidateQueries({ queryKey: claves.facturacionEnHomologacion });
  }, [queryClient]);

  useEffect(() => {
    let pendiente: ReturnType<typeof setTimeout> | undefined;
    let seCorto = false;
    const avisar = () => {
      clearTimeout(pendiente);
      pendiente = setTimeout(actualizar, ESPERA_AGRUPAR_MS);
    };

    siguienteCanal += 1;
    const canal = supabase.channel(`ventas-en-vivo-${String(siguienteCanal)}`);
    for (const tabla of TABLAS) {
      canal.on("postgres_changes", { event: "*", schema: "public", table: tabla }, avisar);
    }
    canal.subscribe((estadoCanal) => {
      if (estadoCanal === REALTIME_SUBSCRIBE_STATES.SUBSCRIBED) {
        setEstado("en-vivo");
        if (seCorto) avisar();
        seCorto = false;
      } else {
        // CHANNEL_ERROR, TIMED_OUT o CLOSED: supabase-js reintenta solo.
        setEstado("sin-conexion");
        seCorto = true;
      }
    });

    return () => {
      clearTimeout(pendiente);
      void supabase.removeChannel(canal);
    };
  }, [actualizar]);

  return { estado, actualizar };
}
