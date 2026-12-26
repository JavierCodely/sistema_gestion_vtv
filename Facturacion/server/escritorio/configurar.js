// Pantalla de primera configuración de la app de escritorio (la sirve server/escritorio.js solo
// mientras falta el .env). Prueba la conexión, guarda y espera a que arranque la app.

export const ESPERA_ARRANQUE_MS = 500;

/** Pregunta /api/salud hasta que responda la app de verdad (máximo `intentos`). */
export async function esperarApp({
  pedir = fetch,
  intentos = 120,
  esperaMs = ESPERA_ARRANQUE_MS,
} = {}) {
  for (let i = 0; i < intentos; i += 1) {
    try {
      const r = await pedir("/api/salud", { cache: "no-store" });
      if (r.ok) return true;
    } catch {
      // Entre que se cierra esta pantalla y arranca la app no responde nadie: se sigue esperando.
    }
    await new Promise((resolve) => setTimeout(resolve, esperaMs));
  }
  return false;
}

export async function montar(
  documento = document,
  { pedir = fetch, ir = (u) => location.replace(u) } = {},
) {
  const $ = (id) => documento.getElementById(id);
  const formulario = $("formulario");
  const error = $("error");
  const estado = $("estado");
  const boton = $("guardar");

  try {
    const datos = await (await pedir("/api/escritorio/estado")).json();
    $("motivo").textContent = datos.motivo ?? "";
    if (datos.ruta) $("ruta").textContent = datos.ruta;
    if (datos.actuales?.supabase_url) $("supabase_url").value = datos.actuales.supabase_url;
    if (datos.actuales?.anon_key) $("anon_key").value = datos.actuales.anon_key;
  } catch {
    // Sin el estado se puede cargar igual.
  }
  $("supabase_url").focus();

  formulario.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    error.textContent = "";
    estado.textContent = "Probando la conexión con la base…";
    boton.disabled = true;
    try {
      const r = await pedir("/api/escritorio/configurar", {
        method: "POST",
        headers: { "Content-Type": "application/json", "X-Configurar-VTV": "1" },
        body: JSON.stringify({
          supabase_url: $("supabase_url").value,
          anon_key: $("anon_key").value,
          db_url: $("db_url").value,
          ca: $("ca").value,
        }),
      });
      const datos = await r.json().catch(() => ({}));
      if (!r.ok) throw new Error(datos.error ?? `Error ${r.status}`);
      estado.textContent = "Guardado. Abriendo la facturación…";
      if (await esperarApp({ pedir })) ir("/");
      else {
        estado.textContent = "";
        error.textContent =
          "Se guardó, pero la facturación no arrancó. Cerrá la ventana y volvé a abrirla.";
      }
    } catch (e) {
      estado.textContent = "";
      error.textContent = e.message;
      boton.disabled = false;
    }
  });
}

if (typeof document !== "undefined" && document.getElementById("formulario")) montar();
