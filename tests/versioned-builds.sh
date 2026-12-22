#!/usr/bin/env bash
# Integration checks for the two locally built and packaged release runtimes.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
unset DXMT_TAG DXMT_SRC DXMT_BUILD DXMT_RUNTIME PATCH DIAGNOSTIC_PATCH ARTIFACT_DIR
export ROOT
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

expect_failure() {
  if "$@" >"$tmp/negative.log" 2>&1; then
    echo "Unexpected success: $*" >&2
    exit 1
  fi
}

(
  set --
  source scripts/dxmt-version.sh
  [[ "$DXMT_TAG" == v0.81 && "$DXMT_RUNTIME" == "$ROOT/dxmt-runtime/v0.81" ]]
)
(
  export DXMT_TAG=v0.81
  source scripts/dxmt-version.sh v0.80
  [[ "$DXMT_TAG" == v0.80 && "$DXMT_BUILD" == "$ROOT/build/v0.80" ]]
)
expect_failure ./scripts/fetch-dxmt.sh ../escape
expect_failure ./scripts/fetch-dxmt.sh v0.80 v0.81
expect_failure env DXMT_SRC="$ROOT/sources/dxmt-v0.81" ./scripts/fetch-dxmt.sh v0.80
expect_failure env ARTIFACT_DIR="$tmp" DXMT_RUNTIME="$ROOT/dxmt-runtime/v0.80" \
  ./scripts/package-dxmt.sh v0.81
grep -q 'Expected v0.81' "$tmp/negative.log"

mkdir -p "$tmp/diagnostic/share/licenses"
printf 'upstream_tag=v0.80\nvariant=diagnostic\n' > "$tmp/diagnostic/share/licenses/SOURCE-PROVENANCE.txt"
expect_failure env ARTIFACT_DIR="$tmp" DXMT_RUNTIME="$tmp/diagnostic" ./scripts/package-dxmt.sh v0.80
grep -q 'Expected a release build' "$tmp/negative.log"

for tag in v0.80 v0.81; do
  runtime="dxmt-runtime/$tag"
  name="dxmt-$tag-builtin"
  (cd artifacts && shasum -a 256 -c "$name.tar.gz.sha256")
  tar -xzf "artifacts/$name.tar.gz" -C "$tmp"
  manifest="$tmp/$name/share/licenses/SOURCE-PROVENANCE.txt"
  grep -Fxq "upstream_tag=$tag" "$manifest"
  grep -Fxq 'variant=release' "$manifest"
  commit="$(git -C "sources/dxmt-$tag" rev-parse "refs/tags/$tag^{commit}")"
  grep -Fxq "upstream_commit=$commit" "$manifest"
  digest="$(shasum -a 256 "patches/$tag/sanitize-output.patch" | awk '{print $1}')"
  grep -Fxq "  $digest  sanitize-output.patch" "$manifest"
  [[ "$(grep -c '\.patch$' "$manifest")" == 1 ]]
  for arch in x86_64-windows i386-windows; do
    for dll in dxgi d3d11 d3d10core winemetal; do
      cmp "$tmp/$name/$arch/$dll.dll" "$runtime/$arch/$dll.dll"
    done
  done
  cmp "$tmp/$name/x86_64-unix/winemetal.so" "$runtime/x86_64-unix/winemetal.so"
done
if cmp -s dxmt-runtime/v0.{80,81}/x86_64-windows/d3d11.dll; then
  echo "Both versions produced identical D3D11 binaries" >&2
  exit 1
fi
echo "Version and archive checks passed."
