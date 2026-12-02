# Development status

## 2026-12-02 — Phase 1 checkpoint, feasibility blocked

Audited revision: `80fc90401f88a31f5da88dcc4c20d2e74c58d6e3`.
The user-supplied `personal-documentations/` directory was already untracked.

Completed: repository/source audit, portability matrix, macOS baseline procedure,
Windows tool discovery, OpenSSL CLI known-answer checks, isolated Swift/Rust probe
source and proposed architecture. Existing application, tests, resources, manifest
and build script are unchanged.

Evidence: SHA1/SHA256/SHA512 HMAC checks passed using Git's OpenSSL 3.2.1 MSYS
binary. `swift --version`, `swift test`, `swift build --target AuthCore` and
`rustc --version` failed because the commands were not found. No Swift compiler
diagnostic, macOS test pass, DLL export verification, Rust link, real TOTP bridge
or clean-machine packaging success is claimed.
The documented Swift DLL and Rust executable build commands were also attempted;
both failed with CommandNotFoundException. Added-file whitespace/local-link checks
passed, and Git confirmed no changes to existing application/build/test files.

Added: `docs/phase1-audit.md`, `docs/architecture.md`, this file, and
`spikes/swift-rust/{Bridge.swift,bridge.h,main.rs,README.md}`.
Only disposable public HMAC vector input was written under ignored `.build/phase1`.

Next checkpoint: provision Windows Swift/MSVC/SDK/Rust and native OpenSSL, execute
the probe and real crypto integration checks, obtain a macOS baseline, then review
Phase 2 authorization. OpenSSL 3.5 LTS is the proposed line; no dependency version
has been pinned or added because native compatibility has not been tested.

Suggested commit: `docs: audit Windows portability and add Swift Rust ABI probe`.
Do not commit or proceed to Phase 2 without user approval. Phase 1 is diagnosed,
not a successful feasibility sign-off. Exact commands and open risks are in
[the audit](phase1-audit.md).
