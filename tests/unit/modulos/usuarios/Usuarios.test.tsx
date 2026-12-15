import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { AuthContext } from "@/modulos/auth/contexto";
import { llamarAdminUsuarios, type UsuarioAdmin } from "@/modulos/usuarios/api/admin-usuarios";
import { Usuarios } from "@/modulos/usuarios/paginas/Usuarios";
import { authDePrueba, perfilDePrueba } from "@tests/soporte/render";
import { reiniciarSupabaseFalso, responder } from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));
vi.mock("@/modulos/usuarios/api/admin-usuarios", () => ({ llamarAdminUsuarios: vi.fn() }));
vi.mock("sonner", () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

function usuario(cambios: Partial<UsuarioAdmin> = {}): UsuarioAdmin {
  return {
    id: "u1",
    nombre: "Ana",
    apellido: "Pérez",
    nombre_completo: "Ana Pérez",
    email: "ana@vtv.local",
    rol: "cajero",
    activo: true,
    puede_facturar: false,
    ...cambios,
  };
}

const ADMIN = usuario({
  id: "a1",
  nombre: "Admin",
  apellido: "Uno",
  nombre_completo: "Admin Uno",
  email: "admin@vtv.local",
  rol: "admin",
});
const ANA = usuario();
const LUIS = usuario({
  id: "u2",
  nombre: "Luis",
  apellido: "Gómez",
  nombre_completo: "Luis Gómez",
  email: "luis@vtv.local",
  puede_facturar: true,
});

function renderUsuarios() {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  const auth = authDePrueba({ perfil: perfilDePrueba({ id: "a1", rol: "admin" }) });
  render(
    <QueryClientProvider client={queryClient}>
      <AuthContext.Provider value={auth}>
        <Usuarios />
      </AuthContext.Provider>
    </QueryClientProvider>,
  );
}

const llamar = vi.mocked(llamarAdminUsuarios);

beforeEach(() => {
  reiniciarSupabaseFalso();
  llamar.mockReset();
  responder("perfiles", "select", { data: [ADMIN, ANA, LUIS] });
});

describe("Usuarios: puede facturar", () => {
  it("la lista muestra quién factura: los admin siempre", async () => {
    renderUsuarios();
    const celda = (email: string) =>
      screen.getByTestId(`usuario-${email}`).querySelector('[data-label="Facturación"]');
    await screen.findByTestId("usuario-ana@vtv.local");
    expect(celda("admin@vtv.local")).toHaveTextContent("Siempre (administrador)");
    expect(celda("ana@vtv.local")).toHaveTextContent("No factura");
    expect(celda("luis@vtv.local")).toHaveTextContent("Puede facturar");
  });

  it("alta de un cajero habilitado para facturar", async () => {
    llamar.mockResolvedValue(usuario({ id: "u3", puede_facturar: true }));
    renderUsuarios();
    await userEvent.click(await screen.findByRole("button", { name: "Nuevo usuario" }));
    const dialogo = screen.getByRole("dialog", { name: "Nuevo usuario" });
    const permiso = within(dialogo).getByRole("switch", { name: "Puede facturar" });
    expect(permiso).not.toBeChecked();
    expect(permiso).toHaveAccessibleDescription(
      "Lo habilita a entrar y facturar en la app de facturación.",
    );
    await userEvent.type(within(dialogo).getByLabelText("Nombre"), "Ana");
    await userEvent.type(within(dialogo).getByLabelText("Apellido"), "Pérez");
    await userEvent.type(within(dialogo).getByLabelText("Email"), "ana2@vtv.local");
    await userEvent.type(
      within(dialogo).getByLabelText("Contraseña", { exact: true }),
      "clave1234",
    );
    await userEvent.click(permiso);
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear usuario" }));
    await waitFor(() => {
      expect(llamar).toHaveBeenCalledWith({
        accion: "crear",
        nombre: "Ana",
        apellido: "Pérez",
        email: "ana2@vtv.local",
        password: "clave1234",
        rol: "cajero",
        puede_facturar: true,
      });
    });
  });

  it("un admin no tiene switch: se explica que factura siempre", async () => {
    renderUsuarios();
    await userEvent.click(await screen.findByRole("button", { name: "Nuevo usuario" }));
    const dialogo = screen.getByRole("dialog", { name: "Nuevo usuario" });
    await userEvent.click(within(dialogo).getByLabelText("Rol"));
    await userEvent.click(await screen.findByRole("option", { name: "Administrador" }));
    expect(within(dialogo).queryByRole("switch", { name: "Puede facturar" })).toBeNull();
    expect(
      within(dialogo).getByText(
        "Los administradores siempre pueden facturar en la app de facturación.",
      ),
    ).toBeInTheDocument();
  });

  it("editar: muestra el permiso guardado y lo manda al guardar", async () => {
    llamar.mockResolvedValue(usuario({ puede_facturar: false }));
    renderUsuarios();
    await userEvent.click(await screen.findByRole("button", { name: "Editar Luis Gómez" }));
    const dialogo = screen.getByRole("dialog", { name: "Editar usuario" });
    const permiso = within(dialogo).getByRole("switch", { name: "Puede facturar" });
    expect(permiso).toBeChecked();
    await userEvent.click(permiso);
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(llamar).toHaveBeenCalledWith({
        accion: "actualizar",
        id: "u2",
        nombre: "Luis",
        apellido: "Gómez",
        rol: "cajero",
        puede_facturar: false,
      });
    });
  });

  it("editar un admin no toca el permiso (factura siempre)", async () => {
    llamar.mockResolvedValue(ADMIN);
    renderUsuarios();
    await userEvent.click(await screen.findByRole("button", { name: "Editar Admin Uno" }));
    const dialogo = screen.getByRole("dialog", { name: "Editar usuario" });
    expect(within(dialogo).queryByRole("switch", { name: "Puede facturar" })).toBeNull();
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(llamar).toHaveBeenCalledWith({
        accion: "actualizar",
        id: "a1",
        nombre: "Admin",
        apellido: "Uno",
        rol: "admin",
      });
    });
  });
});
