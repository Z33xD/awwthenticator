# Awwthenticator for Windows (Phase 3 scaffold)

Status: **scaffold started**. Target stack: **Tauri 2, Rust, React + TypeScript**.
This directory is separate from the macOS application and is not yet functional.

Phase 3 work planned here:

1. Recreate the macOS visual design and interaction in React (Phase 3 A).
2. Keyboard accessibility parity (Phase 3 B).
3. Windows platform integrations: Credential Manager storage, Windows Hello,
   system tray, global shortcut, clipboard, QR/camera/screen capture, notifications
   (Phase 3 C).
4. Security and data compatibility review (Phase 3 D).

Current contents: Tauri/Rust/React project skeleton only.

## Layout

- `src-tauri/` — Tauri 2 Rust host (app lifecycle, commands, Swift bridge).
- `src/` — React + TypeScript frontend.

## Next steps

- Finish Tauri Rust commands and the minimal diagnostic screen that invokes the
  Swift AuthCore bridge.
- Continue Phase 3 implementation from there; stop at the Phase 3 checkpoint
  before final release packaging.
