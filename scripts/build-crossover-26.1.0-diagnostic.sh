#!/usr/bin/env bash
set -euo pipefail

ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
DXMT_TAG="${DXMT_TAG:-v0.80}"
DXMT_SRC="${DXMT_SRC:-$ROOT/sources/dxmt-$DXMT_TAG-diagnostic}"
WINE_PROJECT_ROOT="${WINE_PROJECT_ROOT:-$(cd "$ROOT/../wine-build" && pwd)}"
CROSSOVER_BUILD="${CROSSOVER_BUILD:-$WINE_PROJECT_ROOT/build/crossover-26.1.0}"
DIAGNOSTIC_PATCH="${DIAGNOSTIC_PATCH:-$ROOT/patches/$DXMT_TAG/diagnostic.patch}"
DXMT_BUILD="${DXMT_BUILD:-$ROOT/build-crossover-26.1.0-diagnostic}"
DXMT_RUNTIME="${DXMT_RUNTIME:-$ROOT/dxmt-runtime-crossover-26.1.0-diagnostic}"

if [[ ! -d "$CROSSOVER_BUILD" ]]; then
  echo "missing CrossOver 26.1.0 build: $CROSSOVER_BUILD" >&2
  exit 1
fi

export DXMT_TAG DXMT_SRC DIAGNOSTIC_PATCH
WINE_BUILD="$CROSSOVER_BUILD" \
DXMT_BUILD="$DXMT_BUILD" \
DXMT_RUNTIME="$DXMT_RUNTIME" \
PACKAGE_ARTIFACT=0 \
"$ROOT/scripts/build-dxmt.sh"

echo "CrossOver 26.1.0 diagnostic DXMT runtime: $DXMT_RUNTIME"
