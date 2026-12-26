// Ventana de escritorio de la facturación ARCA del Sistema VTV.
//
// Arranca el servidor de la app (Node que trae el instalador + server/escritorio.js, con la impresión
// integrada) y, cuando avisa `FACTURACION_ESCRITORIO_LISTA <url>`, muestra esa dirección en la
// ventana. Mientras tanto (o si el servidor no arranca) se ve la pantalla local de ui/, que pregunta
// el estado con el comando `estado_servidor` y puede `reintentar`.
//
// El servidor queda con la entrada estándar conectada a esta ventana: si la ventana se cierra (aun de
// golpe), Node se entera y se cierra solo (FACTURACION_ESCRITORIO_VIGILAR).
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::collections::VecDeque;
use std::io::{BufRead, BufReader};
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::{Arc, Mutex};
use std::thread;

use serde::Serialize;
use tauri::{AppHandle, Manager, RunEvent, Url, WebviewUrl, WebviewWindowBuilder};

const VENTANA: &str = "principal";
const LINEA_LISTA: &str = "FACTURACION_ESCRITORIO_LISTA ";
const LINEAS_GUARDADAS: usize = 60;

#[derive(Clone, Serialize, Default)]
struct Estado {
    /// "arrancando" | "lista" | "error"
    etapa: String,
    url: Option<String>,
    error: Option<String>,
    salida: Vec<String>,
}

#[derive(Default)]
struct Servidor {
    proceso: Option<Child>,
    estado: Estado,
    salida: VecDeque<String>,
    /// Dirección de la pantalla local (para volver a ella si el servidor se cae).
    inicio: Option<Url>,
    /// Cambia en cada arranque y al detener: los hilos de un proceso viejo no tocan el estado nuevo.
    generacion: u64,
}

type Compartido = Arc<Mutex<Servidor>>;

/// `\\?\C:\...` (como devuelve Windows la carpeta de recursos) → `C:\...`: Node no siempre lo acepta.
fn sin_prefijo_largo(ruta: PathBuf) -> PathBuf {
    let texto = ruta.to_string_lossy();
    if let Some(resto) = texto.strip_prefix(r"\\?\") {
        if !resto.starts_with("UNC\\") {
            return PathBuf::from(resto);
        }
    }
    ruta
}

fn anotar(compartido: &Compartido, generacion: u64, linea: String) {
    let mut s = compartido.lock().unwrap();
    if s.generacion != generacion {
        return;
    }
    s.salida.push_back(linea);
    while s.salida.len() > LINEAS_GUARDADAS {
        s.salida.pop_front();
    }
}

fn arrancar(app: &AppHandle) -> Result<(), String> {
    let compartido = app.state::<Compartido>().inner().clone();
    let recursos = sin_prefijo_largo(
        app.path()
            .resource_dir()
            .map_err(|e| format!("No se encontró la carpeta de la app: {e}"))?,
    );
    let node = recursos.join("node").join("node.exe");
    let script = recursos.join("app").join("server").join("escritorio.js");
    for archivo in [&node, &script] {
        if !Path::new(archivo).exists() {
            return Err(format!(
                "Falta {} : reinstalá la facturación.",
                archivo.display()
            ));
        }
    }

    let mut comando = Command::new(&node);
    comando
        .arg(&script)
        .current_dir(recursos.join("app"))
        .env("FACTURACION_ESCRITORIO_VIGILAR", "1")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped());
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        const CREATE_NO_WINDOW: u32 = 0x0800_0000;
        comando.creation_flags(CREATE_NO_WINDOW);
    }
    let mut proceso = comando
        .spawn()
        .map_err(|e| format!("No se pudo abrir el servidor de la facturación: {e}"))?;
    let stdout = proceso.stdout.take();
    let stderr = proceso.stderr.take();
    let generacion = {
        let mut s = compartido.lock().unwrap();
        s.generacion += 1;
        s.proceso = Some(proceso);
        s.salida.clear();
        s.estado = Estado {
            etapa: "arrancando".into(),
            ..Default::default()
        };
        s.generacion
    };

    if let Some(err) = stderr {
        let c = compartido.clone();
        thread::spawn(move || {
            for linea in BufReader::new(err).lines().map_while(Result::ok) {
                anotar(&c, generacion, linea);
            }
        });
    }
    if let Some(out) = stdout {
        let c = compartido.clone();
        let app = app.clone();
        thread::spawn(move || {
            for linea in BufReader::new(out).lines().map_while(Result::ok) {
                if let Some(url) = linea.strip_prefix(LINEA_LISTA) {
                    abrir_app(&app, &c, generacion, url.trim());
                } else {
                    anotar(&c, generacion, linea);
                }
            }
            // Se cerró la salida: el servidor terminó.
            servidor_terminado(&app, &c, generacion);
        });
    }
    Ok(())
}

fn abrir_app(app: &AppHandle, compartido: &Compartido, generacion: u64, url: &str) {
    let Ok(destino) = Url::parse(url) else {
        return;
    };
    // Solo esta PC: nunca se abre otra dirección aunque la anuncie el proceso.
    let local = matches!(destino.host_str(), Some("localhost") | Some("127.0.0.1"))
        && destino.scheme() == "http";
    if !local {
        return;
    }
    {
        let mut s = compartido.lock().unwrap();
        if s.generacion != generacion {
            return;
        }
        s.estado.etapa = "lista".into();
        s.estado.url = Some(url.to_string());
    }
    if let Some(ventana) = app.get_webview_window(VENTANA) {
        let _ = ventana.navigate(destino);
    }
}

fn servidor_terminado(app: &AppHandle, compartido: &Compartido, generacion: u64) {
    let inicio = {
        let mut s = compartido.lock().unwrap();
        if s.generacion != generacion {
            return;
        }
        let codigo = s
            .proceso
            .as_mut()
            .and_then(|p| p.wait().ok())
            .and_then(|e| e.code());
        s.proceso = None;
        s.estado.etapa = "error".into();
        s.estado.url = None;
        s.estado.error = Some(match codigo {
            Some(0) | None => "El servidor de la facturación se cerró.".into(),
            Some(c) => format!("El servidor de la facturación se cerró con un error (código {c})."),
        });
        s.estado.salida = s.salida.iter().cloned().collect();
        s.inicio.clone()
    };
    if let (Some(ventana), Some(inicio)) = (app.get_webview_window(VENTANA), inicio) {
        let _ = ventana.navigate(inicio);
    }
}

fn detener(app: &AppHandle) {
    let compartido = app.state::<Compartido>().inner().clone();
    let mut s = compartido.lock().unwrap();
    s.generacion += 1;
    if let Some(mut proceso) = s.proceso.take() {
        // Cerrar la entrada ya alcanza para que Node termine; kill por las dudas.
        drop(proceso.stdin.take());
        let _ = proceso.kill();
        let _ = proceso.wait();
    }
}

#[tauri::command]
fn estado_servidor(estado: tauri::State<'_, Compartido>) -> Estado {
    let s = estado.lock().unwrap();
    let mut e = s.estado.clone();
    if e.etapa != "error" {
        e.salida = s.salida.iter().cloned().collect();
    }
    e
}

#[tauri::command]
fn reintentar(app: AppHandle) -> Result<(), String> {
    detener(&app);
    arrancar(&app).map_err(|e| {
        marcar_error(&app, &e);
        e
    })
}

fn marcar_error(app: &AppHandle, mensaje: &str) {
    let compartido = app.state::<Compartido>().inner().clone();
    let mut s = compartido.lock().unwrap();
    s.estado.etapa = "error".into();
    s.estado.error = Some(mensaje.to_string());
}

fn main() {
    let compartido: Compartido = Arc::new(Mutex::new(Servidor::default()));
    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|app, _args, _cwd| {
            // Una sola facturación abierta: la segunda trae la ventana de la primera.
            if let Some(v) = app.get_webview_window(VENTANA) {
                let _ = v.unminimize();
                let _ = v.show();
                let _ = v.set_focus();
            }
        }))
        .manage(compartido)
        .invoke_handler(tauri::generate_handler![estado_servidor, reintentar])
        .setup(|app| {
            let ventana =
                WebviewWindowBuilder::new(app, VENTANA, WebviewUrl::App("index.html".into()))
                    .title("Facturación ARCA · Sistema VTV")
                    .inner_size(1366.0, 820.0)
                    .min_inner_size(900.0, 600.0)
                    .maximized(true)
                    .build()?;
            {
                let compartido = app.state::<Compartido>().inner().clone();
                compartido.lock().unwrap().inicio = ventana.url().ok();
            }
            let handle = app.handle().clone();
            if let Err(e) = arrancar(&handle) {
                marcar_error(&handle, &e);
            }
            Ok(())
        })
        .build(tauri::generate_context!())
        .expect("no se pudo abrir la ventana de la facturación")
        .run(|app, evento| {
            if let RunEvent::Exit = evento {
                detener(app);
            }
        });
}
