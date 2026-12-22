#!/usr/bin/env bash
set -euo pipefail

ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
source "$ROOT/scripts/dxmt-version.sh"
ARTIFACT_DIR="${ARTIFACT_DIR:-$ROOT/artifacts}"
check_runtime_version

package_root="dxmt-$DXMT_TAG-builtin"
artifact="$package_root.tar.gz"
mkdir -p "$ARTIFACT_DIR"
tmp_dir="$(mktemp -d "$ARTIFACT_DIR/.package-$DXMT_TAG.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT
dest="$tmp_dir/$package_root"
mkdir -p "$dest"/{x86_64-windows,i386-windows,x86_64-unix,share}
for arch in x86_64-windows i386-windows; do
  cp -p "$DXMT_RUNTIME/$arch"/{d3d10core,d3d11,dxgi,winemetal}.dll "$dest/$arch/"
done
cp -p "$DXMT_RUNTIME/x86_64-unix/winemetal.so" "$dest/x86_64-unix/"
cp -p "$DXMT_RUNTIME"/{LICENSE,COPYING.LIB,LICENSE.OLD,THIRD_PARTY_NOTICES.md} "$dest/"
cp -Rp "$DXMT_RUNTIME/share/licenses" "$dest/share/"

(
  cd "$tmp_dir"
  COPYFILE_DISABLE=1 tar -czf "$artifact" "$package_root"
  shasum -a 256 "$artifact" > "$artifact.sha256"
)
mv "$tmp_dir/$artifact" "$tmp_dir/$artifact.sha256" "$ARTIFACT_DIR/"
echo "$ARTIFACT_DIR/$artifact"
cat "$ARTIFACT_DIR/$artifact.sha256"
