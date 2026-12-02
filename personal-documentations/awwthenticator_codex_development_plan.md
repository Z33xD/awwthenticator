# Codex Development Brief: Cross-Platform Awwthenticator (Windows Port)

## Project objective

Create a Windows version of
[Awwthenticator](https://github.com/SR7D3V/awwthenticator) in a fork of
the original repository.

The existing macOS application must remain functional and visually
undisturbed. Do not migrate the macOS UI to Tauri. Add a separate
Windows application using **Tauri 2, Rust, and React + TypeScript**,
while reusing as much of the existing Swift authentication logic as is
practical.

The intended long-term direction is a shared authentication core that
could eventually support macOS, Windows, and potentially Android.
Android is explicitly out of scope for this implementation.

## Non-negotiable engineering principles

1.  **Preserve the macOS application.** Do not replace, redesign, or
    migrate its SwiftUI/AppKit interface. Avoid changing existing macOS
    behaviour. Any necessary changes to shared code must be
    regression-tested on macOS.
2.  **Audit before assuming.** Inspect the actual repository, source
    files, imports, package manifest, dependencies, tests, and build
    scripts before deciding what is portable. Do not assume every file
    in `AuthCore` is platform-independent merely because it is a
    separate target.
3.  **Keep `AuthCore` as an independent Swift package.** Preserve its
    existing authentication implementation wherever possible. Refactor
    only what is necessary to make the shared core portable and callable
    from Windows.
4.  **Do not rewrite the authentication algorithms in Rust or
    TypeScript** unless the feasibility spike proves that reusing the
    Swift core is impractical. If a fallback is necessary, explain the
    evidence and propose the smallest alternative before implementing
    it.
5.  **Use an established cryptographic implementation.** Prefer OpenSSL
    3.x for portable HMAC/SHA operations if the repository currently
    relies on Apple-only CryptoKit APIs. Confirm compatibility with the
    installed Swift toolchain on both macOS and Windows, choose a
    maintained release, review its licence and redistribution
    requirements, and document how the dependency is built and packaged.
    Do not implement cryptographic primitives from scratch. If OpenSSL
    integration proves unsuitable, stop and present evidence-based
    alternatives rather than silently changing libraries.
6.  **Keep platform integrations platform-specific.** macOS continues
    using its existing Keychain, LocalAuthentication, camera/image and
    menu-bar integrations. Windows implementations belong in the
    Windows/Tauri application.
7.  **Preserve the original UX.** Treat the current macOS app as the
    visual and behavioural reference. Recreate its layout, sizing,
    typography, colours, spacing, account interactions, code countdowns,
    search, settings, and keyboard accessibility as closely as possible
    in the Windows frontend.
8.  **No cloud dependency.** Preserve offline operation. Account secrets
    must remain local.
9.  **No premature abstraction.** Share domain logic and data contracts
    where useful, but do not force cross-language abstractions that add
    complexity without enabling real reuse.
10. **Do not commit automatically.** Work in checkpoints. At each
    checkpoint, report what changed, tests/builds run, known issues, and
    suggested commit message. Ask me whether I want to commit before
    proceeding past important checkpoints. Never create a commit, push,
    or open a pull request without explicit approval.

------------------------------------------------------------------------

# Phase 1 --- Repository audit and Windows feasibility spike

### Prompt for Codex

First, inspect the repository thoroughly. Do not make broad
implementation changes yet.

1.  Map the existing project structure, including:
    -   `Package.swift`
    -   all source files under `AuthCore`
    -   all source files under the macOS executable target
    -   tests, resources, scripts, entitlements, and build configuration
2.  Identify:
    -   Apple-only framework imports in `AuthCore`
    -   CryptoKit or other cryptographic dependencies
    -   dependencies on Foundation types or APIs that may behave
        differently on Windows
    -   existing TOTP/HOTP, Base32, account model, `otpauth://` parsing,
        QR decoding, and Google Authenticator migration code
    -   how secrets are currently stored and retrieved
    -   how Touch ID/locking is implemented
    -   how camera, screen capture, image selection, menu-bar UI, global
        shortcuts, clipboard, and notifications are implemented
3.  Establish the existing macOS build and test baseline. Record the
    commands and results. Do not modify the original application simply
    to make the audit easier.
4.  Determine the actual feasibility of compiling the existing
    `AuthCore` package with the available Windows Swift toolchain. Check
    the current Swift Windows support, required SDK/toolchain,
    dependencies, OpenSSL availability, linking model, runtime
    requirements, and packaging implications.
5.  Build a **minimal proof of concept** that exports one or two
    functions from Swift through a stable C ABI and calls them from a
    small Rust program on Windows. At minimum, prove that Rust can call
    a Swift function and receive a result. If practical, prove a real
    TOTP operation as well.
6.  Investigate OpenSSL 3.x integration with Swift Package Manager on
    both platforms. Verify HMAC-SHA1, HMAC-SHA256, and HMAC-SHA512
    availability. Check how OpenSSL libraries and runtime dependencies
    will be distributed with the Windows application.
7.  Do not assume that a Swift package can be linked into Tauri/Rust
    without friction. Explicitly test the compiler output, exported
    symbols, C header, calling convention, linking, Swift runtime
    dependencies, and Windows packaging.
8.  Summarise which parts of the existing code can be retained
    unchanged, which require refactoring, and which must be implemented
    specifically for Windows.

### Phase 1 deliverables

-   A concise repository and dependency audit.
-   A portability matrix for `AuthCore` files/components.
-   A documented macOS baseline.
-   A working or clearly diagnosed Swift-to-Rust C ABI proof of concept.
-   A decision on the practical OpenSSL integration.
-   A proposed final architecture and list of risks.

### Phase 1 checkpoint

Stop and report before starting the full implementation. Include: -
files inspected and any files changed; - exact build/test commands and
outcomes; - proof-of-concept results; - blockers or unresolved risks; -
recommended next steps; - a suggested commit message if there are useful
changes to preserve.

Ask me whether I want to commit the checkpoint and proceed. Do not
commit without my approval.

------------------------------------------------------------------------

# Phase 2 --- Portable AuthCore and Windows application foundation

### Prompt for Codex

Implement the shared-core boundary and establish the Windows application
foundation, using the Phase 1 findings.

## A. Make AuthCore portable

1.  Keep `AuthCore` as an independent Swift package and preserve its
    public behaviour.
2.  Move platform-specific functionality out of the portable core where
    necessary. Keep the core focused on authentication algorithms,
    domain models, provisioning data, and migration parsing.
3.  If CryptoKit is currently used, replace the relevant cryptographic
    operations with the agreed OpenSSL 3.x provider. Use established
    OpenSSL APIs, preferably EVP/HMAC interfaces appropriate to the
    selected OpenSSL version. Do not implement hashes or HMAC manually.
4.  Keep a small crypto abstraction so the authentication algorithms do
    not depend directly on a particular provider.
5.  Preserve TOTP and HOTP behaviour, supported hash algorithms, digit
    lengths, time-step handling, Base32 behaviour, account metadata, and
    provisioning URI compatibility.
6.  Keep QR image acquisition and operating-system camera/screen APIs
    outside `AuthCore`. Retain reusable QR payload parsing and Google
    Authenticator migration decoding/parsing in the core wherever the
    audit confirms they are platform-independent.
7.  Add or retain comprehensive tests, including RFC 4226 and RFC 6238
    vectors, supported hash algorithms, provisioning URI cases,
    malformed input, and migration fixtures.
8.  Ensure the original macOS target still builds and behaves as before.
    Keep existing macOS-specific implementations intact wherever
    possible.

## B. Define clear host/platform boundaries

Do not create a Swift storage protocol and assume Rust can directly
implement it. Swift and Rust are separate language runtimes.

Instead: - Keep the existing Keychain implementation on macOS. -
Implement Windows secret storage in Rust using the Windows Credential
Manager APIs (or a well-justified Windows-native equivalent). - Keep
Windows Hello integration in the Windows host layer. - Keep macOS
LocalAuthentication/Touch ID in the existing macOS host layer. - Define
matching behaviour and data contracts across the two hosts, even if
their implementation interfaces are language-specific.

The storage behaviour must cover saving, retrieving, updating, deleting,
listing account metadata, and handling missing/corrupt entries. Secret
values must not be exposed to frontend JavaScript unnecessarily.

## C. Establish the Windows Tauri project

1.  Add a separate Windows application directory to the existing
    repository. Do not move or replace the existing macOS application.
2.  Set up Tauri 2 with Rust and React + TypeScript.
3.  Keep frontend and backend responsibilities clear:
    -   React: presentation and user interaction.
    -   Rust/Tauri: operating-system integrations, secure storage,
        native commands, and Swift-core bridge.
    -   Swift AuthCore: authentication and reusable domain logic.
4.  Create a narrow, documented C ABI for the AuthCore functions
    required by Windows. Prefer opaque handles or explicit input/output
    buffers, explicit ownership rules, stable error codes, and
    versionable interfaces. Do not expose Swift types directly to Rust.
5.  Add Rust bindings for this interface. Keep unsafe FFI code isolated
    in one module.
6.  Ensure secrets are handled in Rust/native code where practical.
    Avoid sending raw secrets to the React frontend unless a specific
    operation requires it.
7.  Add basic Tauri commands and a minimal diagnostic screen or test
    harness proving that the Windows app can invoke AuthCore.

### Phase 2 deliverables

-   Portable `AuthCore` with cryptographic provider abstraction.
-   OpenSSL integration and dependency/build documentation.
-   Cross-platform test vectors and passing tests.
-   Existing macOS app still building and passing its regression checks.
-   Windows Tauri 2 + React/TypeScript project.
-   Working Swift AuthCore → C ABI → Rust/Tauri call path on Windows.
-   Initial Windows secure-storage and platform-service interfaces.

### Phase 2 checkpoint

Stop before implementing the complete UI and all Windows integrations.
Report: - architecture and public interfaces created; - changed/added
files; - build and test commands/results on macOS and Windows; - FFI and
OpenSSL packaging status; - any compromises or outstanding issues; -
suggested commit message.

Ask me whether I want to commit and proceed. Do not commit without
approval.

------------------------------------------------------------------------

# Phase 3 --- Windows feature implementation and UI recreation

### Prompt for Codex

Build the Windows application to provide feature parity with the
existing macOS application as closely as Windows allows.

## A. Recreate the interface

1.  Study the existing SwiftUI/AppKit interface and its interaction
    patterns before implementing the React frontend.
2.  Reproduce its visual design as closely as possible:
    -   window dimensions and layout;
    -   typography, colours, borders, spacing, and icons;
    -   account list and selected-account presentation;
    -   OTP display and countdown/progress indicator;
    -   search and filtering;
    -   account creation, editing, deletion, and settings;
    -   empty, loading, error, and locked states.
3.  Do not invent a new visual design or add unrelated features.
4.  Use reusable React components and centralised design tokens so
    visual refinements remain consistent.
5.  Keep the Windows app feeling like a compact desktop authenticator,
    not a generic web dashboard.

## B. Keyboard accessibility and interaction parity

Keyboard accessibility is a core requirement, not a later enhancement.

Reproduce the original keyboard workflows wherever applicable: -
predictable tab order; - visible focus indicators; - keyboard navigation
through accounts; - search focus and filtering; - selection and
activation; - code copying; - account creation and management shortcuts
where appropriate; - Escape/back behaviour and sensible focus
restoration; - accessible names, roles, and state announcements.

Use semantic HTML and appropriate ARIA only where native semantics are
insufficient. Avoid mouse-only controls. Document any macOS shortcut
that cannot or should not be reproduced on Windows.

## C. Windows platform integrations

Implement the Windows-specific services in Rust or through maintained
Tauri plugins/native Windows APIs.

1.  **Secure storage:** Windows Credential Manager. Store secret
    material securely; keep non-sensitive account metadata separate if
    appropriate. Never store plaintext secrets in frontend state, logs,
    ordinary configuration files, or unencrypted databases.
2.  **Biometrics:** Windows Hello using supported Windows APIs. Make the
    application lock/unlock flow comparable to the macOS experience. If
    Windows Hello is unavailable or not configured, provide a secure and
    clearly communicated fallback consistent with the original app's
    password/unlock model.
3.  **System tray:** Add a native Windows notification-area icon and the
    expected show/hide/quit interactions.
4.  **Global shortcut:** Use a maintained Tauri 2 plugin or Windows API.
    Handle shortcut registration conflicts and lifecycle cleanup.
5.  **Clipboard:** Implement copying through a native/Tauri-supported
    clipboard integration. Avoid retaining OTP values longer than
    necessary.
6.  **QR and import:**
    -   Use a maintained QR decoder such as ZXing where appropriate.
    -   Use Windows camera APIs for camera input.
    -   Use Windows Graphics Capture for supported screen-capture
        workflows.
    -   Use a native/Tauri file picker for selecting an image.
    -   Pass decoded payloads to the shared Swift parsing/migration
        logic wherever possible.
    -   Reuse Google Authenticator migration parsing from AuthCore if
        the audit confirms it is portable.
7.  **Notifications and file handling:** Implement only the Windows
    equivalents needed to match existing functionality.

Do not add network services or cloud synchronisation.

## D. Security and data compatibility

-   Preserve compatible account provisioning and migration formats.
-   Validate all imported data before saving it.
-   Handle malformed QR payloads and migration files safely.
-   Do not log secrets, OTP values, provisioning URIs containing
    secrets, or decrypted storage contents.
-   Ensure application locking actually protects access to secrets, not
    merely the visual presentation.
-   Ensure temporary files and exported backups are handled safely.
-   Document backup/export security and any differences from macOS.

### Phase 3 deliverables

-   Functional Windows Tauri application.
-   UI closely matching the original macOS design.
-   Keyboard-accessible account management and navigation.
-   Windows system tray, shortcuts, clipboard, storage, and Windows
    Hello integration where supported.
-   QR image/camera/screen workflows and Google Authenticator migration.
-   Compatible account import/export behaviour.
-   No cloud dependency and no plaintext secret persistence.

### Phase 3 checkpoint

Stop when the Windows feature set is implemented, before final release
packaging. Report: - implemented features and any deliberate differences
from macOS; - keyboard accessibility test results; - security/storage
behaviour; - build and test results; - known bugs and limitations; -
suggested commit message.

Ask me whether I want to commit and proceed. Do not commit without
approval.

------------------------------------------------------------------------

# Phase 4 --- Hardening, regression testing, and Windows release

### Prompt for Codex

Prepare the Windows port for a reliable development release while
protecting the original macOS application.

1.  Run all AuthCore unit tests and cross-platform test vectors.
2.  Verify identical OTP output for the same secret, timestamp/counter,
    hash algorithm, digit count, and period on macOS and Windows.
3.  Test account creation, editing, deletion, search, import, export,
    Google Authenticator migration, and malformed input handling.
4.  Test Windows Credential Manager persistence across application
    restarts, lock/unlock, user sessions, missing entries, and storage
    failures.
5.  Test Windows Hello availability, cancellation, failure, and fallback
    behaviour.
6.  Test QR workflows using representative images and camera/screen
    inputs where supported.
7.  Test system tray lifecycle, global shortcut conflicts, clipboard
    behaviour, and window focus restoration.
8.  Test keyboard-only operation throughout the application. Check focus
    order, focus visibility, accessible labels, and screen-reader
    semantics.
9.  Test offline operation. Confirm that no account data or secrets are
    transmitted.
10. Review logs, crash reports, temporary files, frontend/native
    boundaries, and secret lifetime for accidental exposure.
11. Verify the Windows build on a clean environment and document all
    prerequisites.
12. Package the Windows application using the appropriate Tauri 2
    bundling target(s). Document signing requirements, installer output,
    OpenSSL/runtime redistribution, and update limitations. Do not
    configure an auto-updater or publish releases unless explicitly
    requested.
13. Re-run the original macOS build and tests. Confirm that the macOS UI
    and behaviour remain undisturbed.
14. Update the repository README with supported platforms, build
    instructions, architecture, security notes, known limitations, and
    development status. Clearly distinguish the original macOS app from
    the Windows port.

### Phase 4 deliverables

-   Passing test and regression report.
-   Reproducible Windows build instructions.
-   Windows installer/package artifact(s), if the environment supports
    building them.
-   Updated documentation.
-   Known limitations and future work list.
-   Confirmation that the macOS application remains functional and
    unchanged in its user-facing behaviour.

### Final checkpoint

Do not commit, tag, publish, or release automatically. Present the final
test/build report, list all changed files, and propose a commit message.
Ask for explicit approval before committing. Ask separately before
tagging or publishing any release.

------------------------------------------------------------------------

# Working protocol for every phase

Follow these rules throughout the project:

-   Work only on the current phase. Do not silently advance to later
    phases.
-   Inspect existing code before editing it. Prefer small, targeted
    changes over broad rewrites.
-   Preserve existing naming and conventions where practical.
-   Do not delete or replace working macOS functionality to simplify
    Windows development.
-   Keep dependencies minimal and use maintained libraries. Explain
    significant new dependencies.
-   Do not claim a platform feature works until it has been built and
    tested on that platform.
-   If Windows-specific tooling or hardware is unavailable, state
    exactly what could not be tested and provide reproducible commands
    for me to run.
-   If a major technical assumption fails---especially
    Swift/OpenSSL/Rust interoperability---stop, explain the evidence,
    and present alternatives before making an architectural pivot.
-   Keep a short `docs/architecture.md` and update it when architecture
    or interfaces materially change.
-   Keep a `docs/development-status.md` with completed work, current
    status, test results, known issues, and the next checkpoint.
-   At the end of each phase, provide a concise summary, test evidence,
    changed-file overview, known risks, and a suggested commit message.
-   **Always ask before committing.** A checkpoint is a request for my
    review, not permission to commit.
-   Never push, publish, tag, or create a pull request without my
    explicit instruction.

## Start now

Begin with **Phase 1 only**. Audit the repository and establish the
baseline first. Do not start the full Windows implementation until the
feasibility findings and proof of concept have been reviewed with me.
