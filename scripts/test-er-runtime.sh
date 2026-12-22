#!/usr/bin/env bash
# Run against a private test prefix with the patched DXMT already installed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/dxmt-version.sh"
: "${WINE_ROOT:?Set WINE_ROOT to the test Wine runtime directory}"
: "${WINEPREFIX:?Set WINEPREFIX to the test prefix}"
export WINEDEBUG=-all,err+all DXMT_SHADER_CACHE=0
mkdir -p "$DXMT_BUILD"
flags=(-DER_RUNTIME_TEST)
if [[ "$DXMT_TAG" != v0.80 ]]; then
  flags+=(-DER_CHECK_SWAP)
fi
work="$(mktemp -d "$DXMT_BUILD/er-smoke.XXXXXX")"
trap 'rm -rf "$work"' EXIT
cd "$work"
"$ROOT/toolchains/llvm-mingw/bin/x86_64-w64-mingw32-clang" -O2 "${flags[@]}" \
  "$ROOT/tests/nonfinite-marker-smoke.c" -o EternalReturn.exe -ld3d11 -ld3dcompiler_47 -ldxgi -ldxguid

# Use the executable name to select the game profile without a config override.
unset DXMT_CONFIG DXMT_DISABLE_OUTPUT_SANITIZE
"$WINE_ROOT/bin/wine" "$work/EternalReturn.exe"
DXMT_DISABLE_OUTPUT_SANITIZE=1 "$WINE_ROOT/bin/wine" "$work/EternalReturn.exe" control
