// Phase 3 placeholder: native commands will forward to the Swift AuthCore
// bridge once the C ABI and Rust bindings land.

// Tauri commands are added here as the Phase 3 feature set grows.

#[tauri::command]
pub fn version() -> String {
    "0.1.0".to_string()
}
