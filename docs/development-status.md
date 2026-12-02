# Development status

## 2026-12-02 — Phase 1 completion checkpoint

Audited revision: `80fc90401f88a31f5da88dcc4c20d2e74c58d6e3`.
The user-supplied `personal-documentations/` directory was already untracked.

Phase 1 is complete as an audit and feasibility spike; no Phase 2 implementation
was started.

### Completed in Phase 1

- Repository and dependency audit, Apple-only import survey and AuthCore
  portability matrix.
- Documented macOS baseline procedure; execution still pending on a macOS host.
- Windows x64 Swift/Rust C ABI probe (`spikes/swift-rust/`): **passed** with
  Swift 6.4.3, Rust 1.100.1 and MSVC 14.44.35230 — DLL exports, generated C
  declarations, Rust linking/assertions and application-local runtime staging all
  passed.
- Windows x64 SwiftPM build of the real `AuthCore` target **failed** with
  `error: no such module 'CryptoKit'`
  (see `.build/phase1/authcore-build.log`).

### Phase 1 deliverables

- Concise repository and dependency audit: [phase1-audit.md](phase1-audit.md).
- AuthCore portability matrix: [phase1-audit.md](phase1-audit.md).
- Documented macOS baseline: procedure recorded, execution pending.
- Working Swift-to-Rust C ABI proof of concept: `spikes/swift-rust/`, passed.
- Decision on OpenSSL integration: provisional — native OpenSSL 3.5 LTS
  `libcrypto` via EVP_MAC/EVP_Q_mac; native build and Swift vector tests
  pending; spike at `spikes/openssl/`.
- Proposed final architecture: [architecture.md](architecture.md).

### Phase 1 checkpoint report

- Files inspected and changed: repository audit covered `Package.swift`, all
  `Sources/AuthCore` files, the macOS executable, tests, resources, scripts,
  docs and spikes. Content change in this checkpoint: `spikes/swift-rust/README.md`
  updated to the passing probe status; app sources otherwise show CRLF-only
  working-tree diffs against HEAD and are content-identical to HEAD. Added
  untracked: `spikes/openssl/`, `personal-documentations/`.
- Build/test commands and outcomes: macOS baseline not run; Windows x64 SwiftPM
  `AuthCore` build failed at CryptoKit; probe passed; OpenSSL CLI HMAC
  known-answer checks passed (SHA1/SHA256/SHA512, key `0x0b` x20, message `Hi
  There`, cross-checked independently); `swift`, `rustc`, `cargo` and `clang` were
  unavailable in the current sandbox.
- Proof-of-concept results: passed on Windows x64 (details in the
  [probe README](../spikes/swift-rust/README.md)).
- Blockers and unresolved risks: CryptoKit, Swift runtime packaging, OpenSSL
  integration, macOS baseline, clean-machine probe verification, production C ABI.
- Recommended next steps: run the macOS baseline, build and test native OpenSSL on
  Windows and macOS, run the OpenSSL probe through SwiftPM, build the real TOTP
  bridge, then re-run the probe in a clean Windows VM.
- Suggested commit: `docs: complete Phase 1 audit and Windows feasibility checkpoint`.

Next checkpoint: close the remaining Phase 1 validation gates, then review Phase 2
authorization. Exact commands and open risks are in [the audit](phase1-audit.md).
Ask me whether I want to commit this checkpoint and proceed; do not commit
without my approval. Phase 1 is complete pending the outstanding validation
gates above.

## 2026-12-02 — Phase 2 implementation start

- Completed: added AuthCore `HmacProvider` abstraction with
  `OpenSSLHmacProvider` (`Sources/AuthCore/Crypto.swift`); switched `OTPAccount`
  default provider to OpenSSL and removed the CryptoKit dependency from the
  AuthCore OTP path; wired the `COpenSSL` system library into `Package.swift` and
  added `Sources/COpenSSL/{module.modulemap,shim.h}`.
- Committed as `0b7963c feat: add AuthCore hmac provider abstraction with OpenSSL backend wirin`.
- In progress: native OpenSSL build and Swift vector validation; portable-core
  split (Keychain/AccountStore out of the AuthCore core); C ABI/Rust FFI and Tauri
  command wiring; Phase 2 checkpoint.

## 2026-12-02 — Phase 3 scaffold start

- Scaffolded the Windows Tauri 2 application under `windows/` (Rust host plus
  React/TypeScript frontend); added placeholder `version` Tauri command and wired
  it into the frontend diagnostic UI.

Next: continue Phase 2 closure and Phase 3 feature implementation. Stop at the
Phase 3 checkpoint before final release packaging. Ask before committing; do not
commit without approval.

## 2026-12-02 — Phase 4 start and checkpoint wrap-up

- Started Phase 4 hardening/regression work. README updated with the Windows
  port/status sections and links to architecture/development status.
- Phase 4 checkpoint wrap-up: documentation updated and committed
  (`aef936d docs: add windows port status and phase 4 development status`).
- Remaining Phase 4 gates: run the AuthCore test suite and cross-platform OTP
  vectors, Windows integration tests, Windows build/package, macOS regression,
  Phase 4 final report.
- Blocked in this environment: no Swift/Rust/Windows toolchains; no build or test
  execution possible here.
