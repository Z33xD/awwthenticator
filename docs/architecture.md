# Architecture proposal — Phase 1

Status: proposed, not validated end to end. No application code changed.

The existing SwiftUI/AppKit macOS executable continues using AuthCore and its
Keychain, LocalAuthentication, capture and menu-bar integrations. AuthCore is
currently a target in the root Swift package, not a separately published package
or dynamic library product.

After the feasibility gates pass, expose the portable Swift domain code as an
independently consumable library product, keeping the macOS UI intact. Retain
Base32, provisioning/migration parsing, account value semantics and OTP truncation
and formatting. Isolate Keychain and Apple observation code from Windows builds.
Use a small OpenSSL HMAC boundary only after testing it on both platforms.

The separate Windows app will use React/TypeScript for presentation and Rust/Tauri
2 for native commands, storage, lock enforcement, tray, clipboard and acquisition
of QR images. Rust calls the Swift library through a narrow C ABI. Rust does not
implement a Swift Vault protocol. No OTP algorithm is duplicated in Rust or JS.

Production FFI should use explicit buffer lengths/capacities, fixed-width status
codes and caller-owned outputs. Validate imported values and numeric ranges before
calling domain code. No Swift objects, errors or async continuations cross this
boundary. Specify ownership and ABI versioning before implementing it; the scalar
spike is not the production API.

Keep secrets in native code and Windows-native protected storage. Native commands
must enforce lock state, including export, generation and queued imports. The
current macOS privacy screen leaves account secrets resident; copying its visual
behaviour alone does not meet the Windows lock requirement. Preserve save-before-
publish and HOTP counter persistence when implementing the Windows host.

The first build target proposed is Windows x64/MSVC. Other architectures need their
own toolchain, OpenSSL and runtime verification. No Tauri scaffold, cloud service,
updater or Android work is included in Phase 1.

See [audit and feasibility evidence](phase1-audit.md) and
[current development status](development-status.md).
