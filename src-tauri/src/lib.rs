use pyo3::prelude::*;
use std::path::PathBuf;
use tauri::{AppHandle, Manager};

/// Locates the Python runtime root path relative to the resource directory.
fn get_python_runtime_dir(app: &AppHandle) -> PathBuf {
    app.path()
        .resource_dir()
        .expect("failed to get resource directory")
        .join(".python")
}

/// Locates the Python source directory relative to the resource directory.
fn get_python_src_dir(app: &AppHandle) -> PathBuf {
    app.path()
        .resource_dir()
        .expect("failed to get resource directory")
        .join("src-python")
}

/// Adds a path to Python's sys.path.
fn add_to_sys_path(py: Python, path: &str) -> PyResult<()> {
    let sys = py.import("sys")?;
    let paths = sys.getattr("path")?;
    paths.call_method1("insert", (0, path))?;
    Ok(())
}

/// Helper to load python3.dll on Windows to prevent conflicting DLL issues
fn load_python_dll(python_root: &PathBuf) {
    #[cfg(target_os = "windows")]
    {
        use std::os::windows::ffi::OsStrExt;
        use winapi::um::libloaderapi::LoadLibraryW;

        let dll_path = python_root.join("python3.dll");
        if dll_path.exists() {
            println!("[Rust] Loading python3.dll from {:?}", dll_path);
            let wide_path: Vec<u16> = dll_path
                .as_os_str()
                .encode_wide()
                .chain(std::iter::once(0))
                .collect();
            unsafe {
                LoadLibraryW(wide_path.as_ptr());
            }
        } else {
            eprintln!("[Rust] Warning: python3.dll not found at {:?}", dll_path);
        }
    }
}

/// Initialize Python environment and PyO3
fn init_python(app: &AppHandle) -> Result<(), Box<dyn std::error::Error>> {
    let python_root = get_python_runtime_dir(app);
    let python_src = get_python_src_dir(app);

    println!("[Rust] Python Root: {:?}", python_root);
    println!("[Rust] Python Src:  {:?}", python_src);

    load_python_dll(&python_root);

    // Prepare Python Environment
    std::env::set_var("PYTHONHOME", &python_root);
    std::env::set_var("PYTHONPATH", &python_src);

    // Initialize PyO3
    #[allow(deprecated)]
    pyo3::prepare_freethreaded_python();

    // Inject paths into sys.path
    Python::attach(|py| {
        if let Err(e) = add_to_sys_path(py, python_src.to_str().unwrap()) {
            eprintln!("[Rust] Failed to set sys.path: {}", e);
        }
        
        // Add site-packages (Windows specific layout for PBS)
        #[cfg(target_os = "windows")]
        let site_packages = python_root.join("Lib").join("site-packages");
        #[cfg(not(target_os = "windows"))]
        let site_packages = python_root.join("lib").join("python3.14").join("site-packages");
        
        if site_packages.exists() {
             let _ = add_to_sys_path(py, site_packages.to_str().unwrap());
        }
    });

    Ok(())
}

#[tauri::command]
fn greet(name: &str) -> String {
    Python::attach(|py| -> String {
        // Import our main.py
        let main_module = match py.import("main") {
            Ok(m) => m,
            Err(e) => return format!("Failed to import main.py: {}", e),
        };

        // Call the greet function
        let greet_func = match main_module.getattr("greet") {
            Ok(f) => f,
            Err(e) => return format!("Failed to get greet function: {}", e),
        };

        match greet_func.call1((name,)) {
            Ok(result) => result.extract().unwrap_or_else(|e| format!("Extraction failed: {}", e)),
            Err(e) => format!("Python execution failed: {}", e),
        }
    })
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .setup(|app| {
            init_python(app.handle())?;
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![greet])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
