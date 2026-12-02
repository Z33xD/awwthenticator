# Native OpenSSL / SwiftPM probe

This isolated package checks HMAC-SHA1, SHA256, SHA512 and MD5 using the public
RFC 2202/4231 `Hi There` vectors, plus failure handling for an unsupported digest.
It does not change AuthCore or implement OTP algorithms. The C module imports
OpenSSL headers; SwiftPM links the platform's libcrypto directly.

The Windows spike uses the official OpenSSL 3.5.10 source archive:

- URL: https://github.com/openssl/openssl/releases/download/openssl-3.5.10/openssl-3.5.10.tar.gz
- SHA256: `809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03`
- Build: MSVC x64, shared libraries, `no-asm`, `no-makedepend`.
- `no-asm` avoids adding NASM for this feasibility test; a release build should
  evaluate the normal assembly-enabled configuration and rerun the vectors.

From an x64 Visual Studio Developer PowerShell with native Perl on PATH, configure
and build in the extracted source directory. Set an absolute dependency prefix:

```powershell
$opensslPrefix = 'C:/path/to/openssl-native'
perl Configure VC-WIN64A shared no-asm no-makedepend "--prefix=$opensslPrefix"
if ($LASTEXITCODE -ne 0) { throw 'Configure failed' }
nmake
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
nmake test TESTS=test_evp
if ($LASTEXITCODE -ne 0) { throw 'EVP tests failed' }
nmake install_sw
if ($LASTEXITCODE -ne 0) { throw 'Install failed' }
```

From the repository root with Swift on PATH:

```powershell
$env:PATH = "$opensslPrefix/bin;" + $env:PATH
swift run --package-path spikes/openssl -Xcc "-I$opensslPrefix/include" -Xlinker "/LIBPATH:$opensslPrefix/lib" OpenSSLProbe
if ($LASTEXITCODE -ne 0) { throw 'Swift/OpenSSL checks failed' }
```

On macOS, install the same OpenSSL source into a dedicated prefix using its native
Darwin target and `make`, `make test TESTS=test_evp`, `make install_sw`. Then run:

```sh
swift run --package-path spikes/openssl -Xcc "-I$OPENSSL_PREFIX/include" -L "$OPENSSL_PREFIX/lib" -Xlinker -rpath -Xlinker "$OPENSSL_PREFIX/lib" OpenSSLProbe
```

Expected output is the linked OpenSSL version, four passing vectors and a passing
invalid-digest check. See [development status](../../docs/development-status.md)
for observed results; these instructions alone do not establish a platform pass.

For packaging, inspect the executable and libcrypto's actual DLL dependencies;
copy the required DLLs app-locally and rerun without development paths. Include
OpenSSL's Apache-2.0 licence and applicable notices. This scalar/byte probe does not
load Foundation, so the eventual AuthCore DLL needs another dependency audit.
