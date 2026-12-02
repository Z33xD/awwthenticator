# Phase 1: repository audit and Windows feasibility

Audit date: 2026-12-02. Revision: `80fc90401f88a31f5da88dcc4c20d2e74c58d6e3`.
Outcome: reuse looks plausible from source inspection, and the isolated Swift/Rust
C ABI proof of concept **passed on Windows x64** (Swift 6.4.3, Rust 1.100.1, MSVC
14.44.35230). The real `AuthCore` package build on Windows x64 **failed at the first
Apple-only barrier** with `error: no such module 'CryptoKit'`
(`.build/phase1/authcore-build.log`). The macOS regression baseline and the
OpenSSL-in-Swift vectors therefore remain outstanding. No broad implementation
changes or cryptographic rewrite were made.

## Repository map and files inspected

| Files | Responsibility / dependencies |
| --- | --- |
| `Package.swift` | Swift tools 5.10; macOS 14 minimum; AuthCore, Awwthenticator executable and AuthCoreTests targets. No external dependencies, library products or separate AuthCore manifest. |
| `Sources/AuthCore/Base32.swift` | Lenient Base32 decoding. |
| `Sources/AuthCore/OTPAccount.swift` | Codable account model, TOTP/HOTP, countdown, grouping and CryptoKit HMAC. |
| `Sources/AuthCore/OTPLink.swift` | Provisioning URI parser, import result/batch model and errors. |
| `Sources/AuthCore/Migration.swift` | Google transfer protobuf reader/writer and batched export. |
| `Sources/AuthCore/Vault.swift` | Vault protocol, MemoryVault, KeychainVault and Security errors. |
| `Sources/AuthCore/AccountStore.swift` | Main-actor observable list, save-before-publish mutations, deduplication, reorder and HOTP counter increment. |
| `Sources/Awwthenticator/App.swift` | AppKit lifecycle, accessory activation, launch-at-login handling, external URL/file entry points. |
| `Sources/Awwthenticator/AppModel.swift` | Account actions, search, selection, feedback, imports/exports, pasteboard, file picker, demo accounts. |
| `Sources/Awwthenticator/PanelController.swift` | NSStatusBar/NSPanel, focus/positioning, event monitors, Carbon global shortcut and local keyboard commands. |
| `Sources/Awwthenticator/LockController.swift` | Lock settings/timeouts, sleep/session notifications, LAContext authentication and password fallback. |
| `Sources/Awwthenticator/TouchID.swift` | Embedded LocalAuthentication UI, biometrics/Watch, cancellation/continuation handling. |
| `Sources/Awwthenticator/QRCode.swift` | Vision decoding, CoreImage QR generation, ScreenCaptureKit screenshots, NSImage conversion. |
| `Sources/Awwthenticator/CameraView.swift` | AVFoundation capture queue, device selection, Vision scan, migration-batch progress. |
| `Sources/Awwthenticator/RootView.swift` | Navigation, drop import, modal/lock/load states, mascot and accessibility. |
| `Sources/Awwthenticator/ListView.swift` | Search, selection, scrolling, OTP rows, second-aligned countdown and HOTP controls. |
| `Sources/Awwthenticator/Screens.swift` | Add/manual/edit/settings/export views; ServiceManagement login item. |
| `Sources/Awwthenticator/Theme.swift` | Colours, Press Start 2P typography, spacing, controls and pixel shapes. |
| `Sources/Awwthenticator/PixelArt.swift` | Sprite data and CoreGraphics drawing. |
| `Tests/AuthCoreTests/AuthCoreTests.swift` | 12 XCTest methods: Base32, RFC 4226/6238, MD5 bounds, URI parsing, malformed links, independent transfer fixture, 20,000 randomized corrupt transfers, round trip, store semantics, failed-load protection and Keychain round trip. |
| `scripts/build.sh`, `scripts/icon/main.swift` | Swift build, icon generation, bundle/resource assembly, entitlements, signing and install; debug uses `.build/debug-app`, release replaces `/Applications/Awwthenticator.app`. |
| `Resources/Info.plist` | Version 2.4.1/build 8, accessory app, camera/identity descriptions, font path, otpauth schemes. |
| `Resources/Awwthenticator.entitlements`, `Resources/PrivacyInfo.xcprivacy` | Sandbox, camera, user-selected read-only files; no network entitlement; privacy declarations and UserDefaults reason. |
| `Resources/Fonts/*`, `docs/images/*` | Bundled TTF/OFL licence and four reference screenshots/icons inventoried; binary assets not changed or rendered in this audit. |
| `README.md`, `.gitignore`, development plan | Build/UX/security contract, ignored build directories and phased scope. No CI workflows or AGENTS.md found in the repository. |

## AuthCore portability matrix

| Component | Retain | Required boundary / verification |
| --- | --- | --- |
| Base32 | Decoder unchanged initially | Foundation Data/CharacterSet and Unicode uppercasing; preserve acceptance of whitespace, dashes and padding. |
| OTPAccount | Model, counter/time arithmetic, truncation, formatting | Replace CryptoKit HMAC only after provider tests; preserve SHA1/256/512 **and MD5** with its clamped offset. Validate public model inputs at FFI. |
| OTPLink / OTPImport | Parsing and value types | Cross-platform URLComponents percent encoding, plus handling, Unicode label comparison and error strings need fixture parity. |
| Migration | Wire parser/writer, batching | Foundation Data/base64/URL encoding and random batch IDs; retain skipped entries, negative batch IDs, limits and fixtures. |
| Vault / MemoryVault | Protocol and in-memory semantics | Separate Apple Security import/Keychain implementation; Rust storage is its own host implementation, not a Swift protocol conformance. |
| KeychainVault / KeychainError | macOS implementation | Apple-only Security, CF bridging, SecItem APIs and OSStatus. Must not enter Windows target. |
| AccountStore | Mutation rules as behavioural reference | ObservableObject/@Published are Apple Combine dependencies despite only importing Foundation here. Isolate observation/storage from Windows domain builds; validate import visibility on macOS baseline. |

Foundation is not automatically a blocker: Data, Date, UUID, Codable and strings
are expected candidates for reuse. Different Foundation implementations still need
tests for URI decoding/encoding, locale-sensitive comparison, JSON compatibility,
IndexSet operations and concurrency. Never expose Swift Int/Data/String layout
directly through C. Mac-only tests also reference KeychainError/errSecAuthFailed.

The existing package cannot be assumed to compile unchanged on Windows: the
Security and CryptoKit imports and observation APIs are source-level barriers.
This is now partly an observed compiler result: a SwiftPM `AuthCore` build for
Windows x64 with Swift 6.4.3 stopped at `no such module 'CryptoKit'`
(`.build/phase1/authcore-build.log`); the Security and observation APIs were not
reached. A macOS regression baseline is still required before any refactor.

## Behaviour and platform integrations

Secrets and metadata are JSON-encoded together into one generic-password Keychain
item (`com.awwthenticator.vault`, account `accounts`). Load returns an empty list
only for item-not-found; decode/read failures keep the store read-only. Save updates
or adds before publishing. No explicit iCloud synchronisation or per-read biometric
Keychain access control is configured. MemoryVault is used for debug demos/tests.

The lock is a privacy screen: AccountStore loads accounts at construction and
keeps secrets in memory while locked. UI routes gate interaction; unlocking uses
biometrics/Watch or system password. Sleep/session lock triggers lock; closing the
panel starts the configured timeout. Export asks for identity. Windows commands
must independently enforce authorization and secret lifetime, not just hide React.

Camera capture uses AVFoundation and Vision, throttled to roughly 150 ms. Image/PDF
selection uses NSOpenPanel and NSImage; security-scoped access surrounds file reads.
ScreenCaptureKit captures every display excluding this app. QR encoding is CoreImage.
These are outside AuthCore already and require Windows implementations. Migration
payload parsing itself is reusable.

The 440-point panel has content-driven height, 72-point rows, 16-point gutters,
pink/cream pixel styling and Press Start 2P at 10/12/16/24 points. Search focuses on
open. Preserve arrow selection, Option-arrow reorder, Return copy/generate,
Command-N/comma/V and Escape semantics with appropriate Windows key mappings.
HOTP increments and saves before generating, with a 3-second click cooldown.
Countdown is updated each second and marks the final five seconds as expiring.

NSPasteboard uses a concealed-content marker; copy closes the panel after 650 ms.
There is no clipboard-clearing timer. Feedback uses in-app status/dialogs and
accessibility announcements, not OS toast notifications. NSWorkspace/distributed
notifications observe session events. Settings also manage login registration and
global shortcut conflicts. Export displays migration QR codes, not a file backup;
it supports 6/8 digits and TOTP period 30, up to ten accounts per QR code.

## Baseline and local command evidence

Host: Windows PowerShell. No macOS runner or Xcode is connected.

| Command / inspection | Observed result |
| --- | --- |
| `swift --version` | CommandNotFoundException. |
| `rustc --version` | CommandNotFoundException. |
| `swift test` | CommandNotFoundException; no tests executed. |
| `swift build --target AuthCore` | CommandNotFoundException; no compiler invocation. |
| Probe `swiftc -emit-library ...` and `rustc --edition=2024 ...` commands, exactly as listed in the probe README | Both attempted; CommandNotFoundException. No DLL, header, import library or executable produced. |
| `Get-Command swift,rustc,cargo,clang,openssl,cl,dumpbin -ErrorAction SilentlyContinue` | No matching tools on session PATH. |
| Standard install locations | No entries found at `C:/Library/Developer`, `C:/Program Files/Swift`, user `.cargo/bin`, standard Visual Studio/Windows Kits paths checked. This is not an exhaustive disk search. |
| `& 'C:/Program Files/Git/usr/bin/openssl.exe' version -a` | OpenSSL 3.2.1, 30 Jan 2024; `Msys-x86_64`, GCC build. |
| Same executable, `list -mac-algorithms` / `list -digest-algorithms` | Default provider advertises HMAC and SHA1/256/512 plus MD5. |
| Known-answer HMAC checks below | SHA1, SHA256, SHA512 all passed. This tests the bundled CLI, not Swift/SPM or native MSVC linking. |

Git initially rejected sandbox ownership; read-only commands used the per-command
`-c safe.directory='C:/Users/zeesh/Documents/Projects/Random Utilities/awwthenticator'`
override. No global Git configuration was changed.

Final verification: `git diff --exit-code -- Sources Tests Resources Package.swift
scripts README.md .gitignore` produced no differences. Added-file trailing-whitespace
and relative Markdown-link checks passed. These checks do not validate compilation.

macOS baseline is **not established**. On a Mac with Xcode and macOS >=14, record
OS/toolchain versions and run these unchanged-repository commands before refactoring:

```sh
sw_vers
xcodebuild -version
swift --version
swift test
swift build -c release
SIGN_IDENTITY=- ./scripts/build.sh debug
open -n .build/debug-app/Awwthenticator.app --args --demo
```

The debug build avoids installing over the release app. Record Keychain prompts,
test count/failures, keyboard/demo UI results and signing verification. Repeat on
the same Mac after shared-code changes. No success is inferred from source review.

Reproduce the executed HMAC checks from PowerShell at the repository root (public
RFC 2202/4231 test input, never account secrets):

```powershell
New-Item -ItemType Directory -Force .build/phase1 | Out-Null
[IO.File]::WriteAllBytes((Join-Path (Get-Location) '.build/phase1/hmac-input.bin'), [Text.Encoding]::ASCII.GetBytes('Hi There'))
$opensslPath = 'C:/Program Files/Git/usr/bin/openssl.exe'
$expectedMacs = @{
 SHA1 = 'b617318655057264e28bc0b6fb378c8ef146be00'
 SHA256 = 'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7'
 SHA512 = '87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854'
}
foreach ($algorithm in 'SHA1','SHA256','SHA512') {
 $actualMac = & $opensslPath mac -digest $algorithm -macopt ('hexkey:' + ('0b' * 20)) -in .build/phase1/hmac-input.bin HMAC
 if ($LASTEXITCODE -ne 0 -or $actualMac.Trim().ToLowerInvariant() -ne $expectedMacs[$algorithm]) { throw "$algorithm HMAC failed" }
 Write-Output "$algorithm HMAC known-answer check PASS"
}
```

## Swift / Rust / Windows feasibility

[Swift's Windows instructions](https://www.swift.org/install/windows/) provide
x64/ARM64 toolchains and require Visual Studio C++ tools plus the Windows SDK.
Use matching architectures throughout. Proposed initial target: x64 MSVC with
Swift >=6.3, which supports the formal `@c` export attribute. This requirement is
isolated to the spike; it does not raise the existing application's tools version.

[The probe](../spikes/swift-rust/README.md) contains two scalar Swift exports,
an explicit C header and Rust assertions for ABI version and signed integer edge
values. The README supplies DLL/import-library compilation, header/export and
dependency inspection, Rust link/run and clean-machine acceptance steps. The
developer-machine run **passed on Windows x64** with Swift 6.4.3, Rust 1.100.1 and
MSVC 14.44.35230: undecorated exports `aww_spike_version`/`aww_spike_echo`,
generated C declarations compatible with `bridge.h`, Rust linking/assertions and
application-local runtime staging all succeeded. Real TOTP cannot yet be
demonstrated without resolving CryptoKit and compiling the real core; the
clean-machine re-run remains an open gate.

Use a DLL plus MSVC import library first. A stable C calling convention avoids
exposing Swift ABI details, but does not eliminate Swift runtime dependencies.
Inspect actual PE imports recursively; stage the matching Swift runtime, Foundation
dependencies when used, OpenSSL and MSVC runtime. Repeat on a machine without SDKs
or developer PATH. Do not assume static linking removes the runtime, nor copy
Git's POSIX-dependent crypto into a native MSVC application.

## OpenSSL decision and remaining integration work

Provisional choice: **native OpenSSL 3.5 LTS, libcrypto only**, pending build and
vector tests on both hosts. The [support lifecycle](https://mirror.openssl-corporation.org/lifecycle.html)
lists 3.5 support through April 2030. Pin the maintained 3.5 patch and source digest
when provisioning; no release binary has been selected or installed in this audit.
The locally tested 3.2.1 MSYS executable is evidence of algorithm availability only.

Use [EVP_MAC / EVP_Q_mac](https://docs.openssl.org/3.5/man3/EVP_MAC/) for HMAC with
SHA1, SHA256, SHA512 and existing MD5 compatibility. Preserve truncation in Swift;
check native failures and output length rather than returning a fabricated code.
Do not introduce TLS/network operations or hand-written hashes.

SwiftPM can import a C header via a system-library module map. Its
[system-library guidance](https://github.com/swiftlang/swift-package-manager/blob/main/Sources/PackageManagerDocs/Documentation.docc/Dependencies/AddingSystemLibraryDependency.md)
allows explicit compiler options when pkg-config is absent. Proposed experiment:
an isolated `COpenSSL` module map including `openssl/evp.h`, with the installed
include directory and native library search path. Use `crypto` on macOS and the
actual MSVC `libcrypto.lib` on Windows; don't hard-code a Homebrew prefix or assume
Unix library naming on Windows. SwiftPM does not build or redistribute OpenSSL
merely because a system-library target exists.

Build native Windows OpenSSL following its
[Windows build notes](https://raw.githubusercontent.com/openssl/openssl/openssl-3.5/NOTES-WINDOWS.md):
MSVC developer environment, Perl and NASM; `perl Configure VC-WIN64A shared`,
`nmake`, `nmake test`, then install into a dedicated dependency prefix. These
commands have not been run. For macOS, build the same pinned source using the
appropriate Darwin architecture target, `make`, `make test`, then install to a
dedicated prefix. Test all HMAC vectors through Swift on both platforms and retain
the original OTP RFC tests. OpenSSL suitability is not yet an approved finding.

Bundle the resulting libcrypto DLL and verified dependencies with the Windows
application using safe application-local loading; no global PATH dependency. Only
package provider modules/config if the selected build needs them. On macOS, verify
dylib install names/rpaths and code-sign nested libraries before signing the app.
Exact runtime closure and installer layout are unresolved until actual binaries
exist. [OpenSSL 3.x uses Apache 2.0](https://www.openssl-library.org/source/license/);
include its licence and applicable notices, retain attribution and record changes.
Review Swift/MSVC runtime redistribution separately. No repository-level project
licence file was found; clarify distribution rights before publishing a fork.

## Risks and next checkpoint

1. Install/provision Swift, Rust MSVC, C++ tools/SDK and native OpenSSL; run the
   isolated probe before deciding the production boundary. Missing tools do not
   prove Swift reuse is impractical and do not justify a Rust OTP rewrite.
2. Obtain an actual macOS baseline. Separate Apple storage/observation dependencies
   only after review, preserving import/API compatibility for the existing app.
3. Run Swift/OpenSSL HMAC and original OTP/migration vectors on both platforms.
   Add MD5 parity and Foundation URI/JSON edge cases before changing providers.
4. Address native input validation in the eventual boundary: the public account
   initializer accepts invalid periods/digits/counters; repeated HOTP increments
   can overflow Int64; malformed decoded storage must not reach trapping arithmetic.
   These are existing audit findings, left unchanged in Phase 1.
5. Test Windows storage size limits/atomicity, lock enforcement, error recovery and
   clean-machine DLL loading before building the full UI. Credential Manager is
   not automatically a drop-in replacement for the single JSON Keychain item.

Stop here for review. No Phase 2 implementation, commit, push or PR was performed.
Suggested commit: `docs: audit Windows portability and add Swift Rust ABI probe`.
