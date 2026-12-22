# ER DXMT Build


Builds DXMT `v0.80` and `v0.81` with the Eternal Return output sanitization patch. The default is `v0.81`.

CrossOver 26.1.0-only investigation instructions are in
[`docs/crossover-26.1.0-er-diagnostics.md`](docs/crossover-26.1.0-er-diagnostics.md).

The patch only adds `d3d11.sanitizeOutput` and enables it for `EternalReturn.exe`. It does not enable `dxgi.forceSDR`, `sampleNaNToZero`, or `defuseFma` for Eternal Return.


## Patched DXMT Binary Repository
[Link](https://github.com/Bob-Ddong-Iri-Hoyo/anka-snack-house)

## License

Original standalone project material authored by `fabyday` is released under
the MIT License in [`LICENSE`](LICENSE). DXMT patches and the patched runtime
retain the applicable DXMT notices: the current LGPL-2.1-or-later notice is in
[`LICENSES/DXMT-LICENSE`](LICENSES/DXMT-LICENSE), its full text is in
[`COPYING.LIB`](COPYING.LIB), and the MIT notice originally shipped with DXMT
v0.80 is preserved in [`LICENSE.OLD`](LICENSE.OLD). Wine and other third-party
components retain their own terms.

See [`LICENSES/README.md`](LICENSES/README.md) for the path-based scope and
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for the component list.

## What Is Included

- `patches/{tag}/sanitize-output.patch`
  Version-specific shader patch for Eternal Return.
- `scripts/fetch-dxmt.sh`
  Clones DXMT from GitHub, checks out the requested tag, initializes submodules, and applies the patch.
- `scripts/fetch-toolchains.sh`
  Fetches and builds the local toolchains under `./sources`, `./build`, and `./toolchains`.
- `scripts/build-dxmt.sh`
  Builds builtin Wine DLLs/SO into `./dxmt-runtime/{tag}` and packages `artifacts/dxmt-{tag}-builtin.tar.gz`.
- `scripts/package-dxmt.sh`
  Packages an existing `./dxmt-runtime/{tag}` directory as `artifacts/dxmt-{tag}-builtin.tar.gz`, with a matching `dxmt-{tag}-builtin/` top-level directory inside the archive.
- `scripts/stage-dxmt-licenses.sh`
  Builds the runtime's `share/licenses/` tree from the exact DXMT, LLVM,
  MinGW-w64, and Wine sources used for the build.
- `scripts/install-to-wine-stable.sh`
  Installs `./dxmt-runtime/{tag}` into Wine Stable's builtin DLL directories with a timestamped backup.
- `toolchains/`, `sources/`, `build/`, `dxmt-runtime/`, and `artifacts/`
  Generated locally and ignored by git.

## Requirements

- macOS with Xcode command line tools
- `git`
- `curl`
- `cmake`
- `meson`
- `ninja`
- A Wine build tree for builtin DLL builds

By default, the builtin Wine build path is repo-relative:

```text
./wine-build/build64
```

Put or symlink a Wine build there, or override it with `WINE_BUILD`.

## 1. Fetch Toolchains

```sh
./scripts/fetch-toolchains.sh
```

This creates versioned source/build/install paths:

```text
./sources/llvm-project-llvmorg-15.0.7
./sources/llvm-mingw-20260407-ucrt-macos-universal.tar.xz
./build/llvm-llvmorg-15.0.7
./toolchains/llvm-llvmorg-15.0.7
./toolchains/llvm-mingw-20260407-ucrt-macos-universal
./toolchains/llvm
./toolchains/llvm-mingw
```

The last two are symlinks used by the build scripts.

## 2. Select a version

The first positional argument takes precedence over `DXMT_TAG`. The default is
`v0.81`. Use the exact upstream tag, including the leading `v` and trailing zero.

```sh
./scripts/fetch-dxmt.sh v0.80
./scripts/fetch-dxmt.sh v0.81
```

Fetching is optional. Each build checks that the source matches the selected tag
and patch. If the checkout contains other edits, the script stops. Move that
directory aside or choose a fresh `DXMT_SRC` to preserve local changes.
The v0.80 marker diagnostic uses `sources/dxmt-v0.80-diagnostic` and a second
patch at `patches/v0.80/diagnostic.patch`. Keep any previous diagnostic
checkout separate from the release source.

## 3. Build builtin DXMT

Set `WINE_BUILD` once or use the symlink described above.

```sh
export WINE_BUILD=/path/to/wine-build/build64
./scripts/build-dxmt.sh v0.80
./scripts/build-dxmt.sh v0.81
```

| Purpose | v0.80 | v0.81 |
| --- | --- | --- |
| Source | `sources/dxmt-v0.80` | `sources/dxmt-v0.81` |
| Patch | `patches/v0.80/sanitize-output.patch` | `patches/v0.81/sanitize-output.patch` |
| Meson build | `build/v0.80/` | `build/v0.81/` |
| Runtime | `dxmt-runtime/v0.80/` | `dxmt-runtime/v0.81/` |
| Archive | `artifacts/dxmt-v0.80-builtin.tar.gz` | `artifacts/dxmt-v0.81-builtin.tar.gz` |

Each archive has a matching `.sha256` file. The top-level directory contains
`i386-windows`, `x86_64-windows`, `x86_64-unix`, and license notices.
`share/licenses/SOURCE-PROVENANCE.txt` lists the upstream commit, build variant,
patch repository commit and checksums of the applied patches. Commit source
changes before preparing release archives.

To repackage a built runtime or verify both archives, run

```sh
./scripts/package-dxmt.sh v0.81
./tests/versioned-builds.sh
```

Set `PACKAGE_ARTIFACT=0` to skip packaging or `DXMT_JOBS` to cap compiler
parallelism. If you override the source, build or runtime directories, use a
different path for each version. The install and packaging commands check the
runtime tag and reject diagnostic builds.

### Verify the runtime

Use a private test prefix and Wine runtime that both contain the new DLLs.
The test compiles a small D3D11 executable named `EternalReturn.exe` to select
the game's profile. On v0.81 it swaps and restores the immediate context.
Both versions render one
RGBA32F pixel and read it back. The default pass must replace NaN and both
infinities with zero while preserving 0.5. A second pass disables the fix and
checks that the original values survive. Both passes disable the shader cache.

```sh
WINE_ROOT=/path/to/test-wine WINEPREFIX=/path/to/test-prefix ./scripts/test-er-runtime.sh v0.81
```

## 4. Install Into Wine Stable

```sh
./scripts/install-to-wine-stable.sh
```

Defaults:

```text
APP_WINE=/Applications/Wine Stable.app/Contents/Resources/wine
DXMT_RUNTIME=./dxmt-runtime/v0.81
BACKUP_ROOT=./backups
```

Override example:

```sh
APP_WINE="/Applications/Wine Stable.app/Contents/Resources/wine" \
DXMT_RUNTIME="./dxmt-runtime/v0.81" \
BACKUP_ROOT="./backups" \
./scripts/install-to-wine-stable.sh
```

The install script prints the backup path and SHA-256 hashes for the installed files.

## 5. Set Wine Overrides

For the target Wine prefix, use builtin DXMT first:

```text
d3d10core = builtin,native
d3d11     = builtin,native
dxgi      = builtin,native
winemetal = builtin,native
```

Example:

```sh
WINEPREFIX="/path/to/wine-prefix" winecfg
```

Then set the DLL overrides in the Libraries tab.

## 6. Run Eternal Return

Disable the DXMT shader cache for a clean test:

```sh
DXMT_SHADER_CACHE=0 /path/to/your/steam-launcher.sh
```

To verify that this patch is the active fix, disable only output sanitize:

```sh
DXMT_SHADER_CACHE=0 DXMT_DISABLE_OUTPUT_SANITIZE=1 /path/to/your/steam-launcher.sh
```

If the original corruption comes back with `DXMT_DISABLE_OUTPUT_SANITIZE=1`, the sanitize-output path is confirmed.

## Useful Environment Variables

```text
DXMT_REPO
DXMT_TAG
DXMT_SRC
PATCH
WINE_BUILD
DXMT_BUILD
DXMT_JOBS
DXMT_RUNTIME
LLVM_NATIVE
LLVM_NATIVE_TAG
LLVM_PROJECT_REPO
LLVM_PROJECT_SRC
LLVM_NATIVE_BUILD
LLVM_NATIVE_INSTALL
LLVM_MINGW_VERSION
LLVM_MINGW_NAME
LLVM_MINGW_ARCHIVE
LLVM_MINGW_URL
LLVM_MINGW_INSTALL
APP_WINE
BACKUP_ROOT
WINE_INSTALL
PREFIX
ARTIFACT_DIR
PACKAGE_ARTIFACT
```

Typical defaults:

```text
DXMT_REPO=https://github.com/3Shain/dxmt.git
DXMT_TAG=v0.81
DXMT_SRC=./sources/dxmt-v0.81
DXMT_BUILD=./build/v0.81
PATCH=./patches/v0.81/sanitize-output.patch
LLVM_NATIVE_TAG=llvmorg-15.0.7
LLVM_MINGW_VERSION=20260407
WINE_BUILD=./wine-build/build64
DXMT_RUNTIME=./dxmt-runtime/v0.81
BACKUP_ROOT=./backups
ARTIFACT_DIR=./artifacts
PACKAGE_ARTIFACT=1
```
