# certs/ (carpeta vieja: ya no se usa)

Los certificados **ya no van acá** (esta carpeta está dentro del proyecto, que puede estar
sincronizada con OneDrive). La app guarda el certificado (`.crt`), la clave privada (`.key`), el
pedido (`.csr`) y los tickets de ARCA, **solo en esta PC y solo para tu usuario**, en:

```
%LOCALAPPDATA%\FacturacionVTV\certs\        (Linux/Mac: ~/.facturacion-vtv/certs/)
  homologacion\   certificado.crt · clave.key · pedido.csr
  produccion\     certificado.crt · clave.key · pedido.csr
  tickets\        tickets de WSAA (los renueva solo el SDK)
```

o en la carpeta que diga `FACTURACION_DIR_CERTS` en el `.env` (que también vive fuera del proyecto:
ver el README). Si quedaron archivos acá, la app avisa al arrancar cómo moverlos (no los mueve sola);
después borralos de acá (dejá solo este LEEME) y de la papelera de OneDrive.

- **La clave `.key` no se comparte nunca** y tiene que tener una copia de seguridad (pendrive o
  gestor de contraseñas). Si se pierde, hay que generar un certificado nuevo en ARCA.
