# Swift to Rust feasibility probe

Status: **passed on Windows x64** with Swift 6.4.3, Rust 1.100.1 and MSVC
14.44.35230. The DLL exports, generated C declarations, Rust linking/assertions
and application-local runtime staging were checked. This is not an AuthCore implementation.
It tests C symbol export, signed 32-bit arguments and unsigned 32-bit results,
without strings, allocation, secrets, async work or Swift object ownership.

Use Swift >= 6.3 (`@c`, [SE-0495](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0495-cdecl.md))
and Rust's `x86_64-pc-windows-msvc` target with the matching Windows SDK/MSVC
environment. The original app's manifest is unchanged. Run from the repository
root in a Developer PowerShell with Swift runtime directories on PATH. For the
per-user Swift installer used here, initialize the existing shell explicitly:

```powershell
& 'C:/Program Files (x86)/Microsoft Visual Studio/2022/BuildTools/Common7/Tools/Launch-VsDevShell.ps1' -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
$swiftRoot = "$env:LOCALAPPDATA/Programs/Swift"
$env:SDKROOT = "$swiftRoot/Platforms/6.4.3/Windows.platform/Developer/SDKs/Windows.sdk"
$env:PATH = "$swiftRoot/Toolchains/6.4.3+Asserts/usr/bin;$swiftRoot/Runtimes/6.4.3/usr/bin;$env:USERPROFILE/.cargo/bin;" + $env:PATH
```

Without SDKROOT the initial compiler run could not load the standard library.
The sandbox also denied execution of installed Swift/Clang binaries; the checks
were run with approved host execution. Build and run:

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

Observed: undecorated exports `aww_spike_version` and `aww_spike_echo`, generated
C declarations compatible with `bridge.h`, and `Swift C ABI checks passed`.
`/IMPLIB` and header emission worked with this compiler.

Both headers compiled together with `clang-cl /TC /Zs`; the handwritten header
also compiled with MSVC `cl /TC /Zs`. MSVC rejected the generated header's Clang
attributes, so keep the small C contract for MSVC consumers. Reproduce:

```powershell
@('#include "bridge.h"', '#include "generated.h"') | Set-Content -Encoding ascii .build/phase1/header-check.c
clang-cl /nologo /TC /Zs /Ispikes/swift-rust /I.build/phase1 .build/phase1/header-check.c
if ($LASTEXITCODE -ne 0) { throw 'Generated/header compatibility failed' }
'#include "bridge.h"' | Set-Content -Encoding ascii .build/phase1/plain-header-check.c
cl /nologo /TC /Zs /Ispikes/swift-rust .build/phase1/plain-header-check.c
if ($LASTEXITCODE -ne 0) { throw 'MSVC header check failed' }
```

The dependency inspection found `swiftCore.dll`, `MSVCP140.dll` and
`VCRUNTIME140.dll`, plus Windows system/UCRT DLLs. Copying those three runtime
files beside `AwwSpike.dll` and `bridge-check.exe` passed with PATH restricted to
Windows directories:

```powershell
New-Item -ItemType Directory -Force .build/phase1/staged | Out-Null
Copy-Item .build/phase1/AwwSpike.dll,.build/phase1/bridge-check.exe -Destination .build/phase1/staged
foreach ($runtimeFile in 'swiftCore.dll','msvcp140.dll','vcruntime140.dll') {
    Copy-Item "$swiftRoot/Runtimes/6.4.3/usr/bin/$runtimeFile" -Destination .build/phase1/staged
}
$previousPath = $env:PATH
try {
    $env:PATH = "$env:SystemRoot/System32;$env:SystemRoot"
    & ./.build/phase1/staged/bridge-check.exe
    if ($LASTEXITCODE -ne 0) { throw 'Staged bridge failed' }
} finally { $env:PATH = $previousPath }
```

Remaining release verification: run in a clean Windows VM without Swift,
Rust, Git or developer PATH entries. Record actual DLL filenames, versions,
architecture and licences; do not infer a distributable from a developer-machine
run. A scalar probe may not pull in Foundation; repeat dependency inspection when
the real core is linked.

Real TOTP is deferred until the CryptoKit dependency can be replaced
and validated in the shared Swift core. Do not add a second OTP implementation to
this probe. See [the audit](../../docs/phase1-audit.md) for remaining gates.
