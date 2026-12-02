# Swift to Rust feasibility probe

Status: source prepared, **not compiled or executed**. Swift, Rust and MSVC tools
were unavailable in the audit session. This is not an AuthCore implementation.
It tests C symbol export, signed 32-bit arguments and unsigned 32-bit results,
without strings, allocation, secrets, async work or Swift object ownership.

Use Swift >= 6.3 (`@c`, [SE-0495](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0495-cdecl.md))
and Rust's `x86_64-pc-windows-msvc` target with the matching Windows SDK/MSVC
environment. The original app's manifest is unchanged. Run from the repository
root in a Developer PowerShell with Swift runtime directories on PATH:

```powershell
swift --version
rustc -vV
New-Item -ItemType Directory -Force .build/phase1 | Out-Null
swiftc -emit-library -module-name AwwSpike spikes/swift-rust/Bridge.swift -emit-clang-header-path .build/phase1/generated.h -o .build/phase1/AwwSpike.dll -Xlinker /IMPLIB:.build/phase1/AwwSpike.lib
if ($LASTEXITCODE -ne 0) { throw 'Swift build failed' }
dumpbin /exports .build/phase1/AwwSpike.dll
dumpbin /dependents .build/phase1/AwwSpike.dll
Get-Content .build/phase1/generated.h
rustc --edition=2024 --target x86_64-pc-windows-msvc spikes/swift-rust/main.rs -L native=.build/phase1 -o .build/phase1/bridge-check.exe
if ($LASTEXITCODE -ne 0) { throw 'Rust link failed' }
dumpbin /dependents .build/phase1/bridge-check.exe
& ./.build/phase1/bridge-check.exe
if ($LASTEXITCODE -ne 0) { throw 'Bridge assertions failed' }
```

Expected: undecorated exports `aww_spike_version` and `aww_spike_echo`, generated
C declarations compatible with `bridge.h`, and `Swift C ABI checks passed`.
These are acceptance criteria, not recorded successes. Inspect the generated
header before running Rust; a successful compiler invocation alone is insufficient.
If `/IMPLIB` or header emission differs in the selected compiler, record its
diagnostic and resolve it before declaring success.

Next, recursively inspect dependencies of the produced DLLs and stage the required
Swift runtime and MSVC redistributables alongside this executable using their
supported redistribution mechanisms. Run in a clean Windows VM without Swift,
Rust, Git or developer PATH entries. Record actual DLL filenames, versions,
architecture and licences; do not infer a distributable from a developer-machine
run. A scalar probe may not pull in Foundation; repeat dependency inspection when
the real core is linked.

Real TOTP is intentionally deferred until the CryptoKit dependency can be replaced
and validated in the shared Swift core. Do not add a second OTP implementation to
this probe. See [the audit](../../docs/phase1-audit.md) for remaining gates.
