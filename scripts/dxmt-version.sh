# Shared by the build, packaging and installation commands.
# A positional tag takes precedence over the environment.
DXMT_TAG="${1-${DXMT_TAG:-v0.81}}"
if [[ $# -gt 1 || ! $DXMT_TAG =~ ^v[0-9]+[.][0-9]+([.][0-9]+)?$ ]]; then
  echo "Usage: $0 [vMAJOR.MINOR[.PATCH]]" >&2
  exit 2
fi
DXMT_SRC="${DXMT_SRC:-$ROOT/sources/dxmt-$DXMT_TAG}"
DXMT_BUILD="${DXMT_BUILD:-$ROOT/build/$DXMT_TAG}"
DXMT_RUNTIME="${DXMT_RUNTIME:-$ROOT/dxmt-runtime/$DXMT_TAG}"
PATCH="${PATCH:-$ROOT/patches/$DXMT_TAG/sanitize-output.patch}"
[[ $PATCH = /* ]] || PATCH="$PWD/$PATCH"
DXMT_VARIANT=release
DXMT_PATCHES=("$PATCH")
if [[ -n "${DIAGNOSTIC_PATCH:-}" ]]; then
  DXMT_VARIANT=diagnostic
  [[ $DIAGNOSTIC_PATCH = /* ]] || DIAGNOSTIC_PATCH="$PWD/$DIAGNOSTIC_PATCH"
  DXMT_PATCHES+=("$DIAGNOSTIC_PATCH")
fi

check_source_version() {
  local revision
  if ! revision="$(git -C "$DXMT_SRC" rev-parse --verify --quiet "refs/tags/$DXMT_TAG^{commit}")" ||
     [[ "$revision" != "$(git -C "$DXMT_SRC" rev-parse HEAD)" ]]; then
    echo "Expected $DXMT_TAG in $DXMT_SRC. Use a separate DXMT_SRC." >&2
    exit 1
  fi
}

check_runtime_version() {
  local manifest="$DXMT_RUNTIME/share/licenses/SOURCE-PROVENANCE.txt"
  if ! grep -Fxq "upstream_tag=$DXMT_TAG" "$manifest"; then
    echo "Expected $DXMT_TAG in $manifest. Rebuild before using this runtime." >&2
    exit 1
  fi
  if ! grep -Fxq "variant=${1:-release}" "$manifest"; then
    echo "Expected a ${1:-release} build in $DXMT_RUNTIME." >&2
    exit 1
  fi
}
