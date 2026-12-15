// Ingreso con el email y la contraseña del Sistema VTV (solo los usuarios habilitados para facturar).

import { h, reemplazar, campo } from "../lib/dom.js";

export function montar(raiz, { api, mensaje, alEntrar }) {
  const email = campo("Email", {
    type: "email",
    name: "email",
    autocomplete: "username",
    required: true,
  });
  const clave = campo("Contraseña", {
    type: "password",
    name: "password",
    autocomplete: "current-password",
    required: true,
  });
  const ver = h(
    "button",
    {
      type: "button",
      class: "boton chico",
      "aria-pressed": "false",
      onclick: () => {
        const mostrar = clave.input.type === "password";
        clave.input.type = mostrar ? "text" : "password";
        ver.setAttribute("aria-pressed", String(mostrar));
        ver.textContent = mostrar ? "Ocultar contraseña" : "Mostrar contraseña";
      },
    },
    "Mostrar contraseña",
  );
  const error = h("p", { class: "error", role: "alert" });
  const entrar = h("button", { type: "submit", class: "boton primario grande" }, "Entrar");

  const formulario = h(
    "form",
    {
      class: "tarjeta login",
      novalidate: true,
      onsubmit: async (ev) => {
        ev.preventDefault();
        error.textContent = "";
        if (!email.input.value.trim() || !clave.input.value) {
          error.textContent = "Escribí tu email y tu contraseña.";
          return;
        }
        entrar.disabled = true;
        entrar.textContent = "Entrando…";
        try {
          await api.iniciarSesion(email.input.value.trim(), clave.input.value);
          alEntrar();
        } catch (e) {
          error.textContent =
            e.status === 400 || e.status === 401
              ? "El email o la contraseña no son correctos."
              : e.message;
          entrar.disabled = false;
          entrar.textContent = "Entrar";
        }
      },
    },
    h("h1", {}, "Facturación ARCA"),
    h("p", {}, "Ingresá con tu usuario del Sistema VTV."),
    mensaje ? h("p", { class: "info", role: "status" }, mensaje) : null,
    email.fila,
    clave.fila,
    ver,
    error,
    entrar,
  );
  reemplazar(raiz, h("main", { id: "contenido", class: "pantalla-login" }, formulario));
  email.input.focus();
}
