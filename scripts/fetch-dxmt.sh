#!/usr/bin/env bash
set -euo pipefail

ROOT="${ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
source "$ROOT/scripts/dxmt-version.sh"
DXMT_REPO="${DXMT_REPO:-https://github.com/3Shain/dxmt.git}"
for patch_file in "${DXMT_PATCHES[@]}"; do
  [[ -f "$patch_file" ]] || { echo "Missing patch: $patch_file" >&2; exit 1; }
done
if [[ ! -e "$DXMT_SRC/.git" ]]; then
  mkdir -p "$(dirname "$DXMT_SRC")"
  git clone --branch "$DXMT_TAG" "$DXMT_REPO" "$DXMT_SRC"
fi
check_source_version
git -C "$DXMT_SRC" submodule update --init --recursive

# Compute the expected tree without changing the checkout or its index.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
expected="$(
  set -e
  export GIT_INDEX_FILE="$tmp/index"
  git -C "$DXMT_SRC" read-tree HEAD
  for patch_file in "${DXMT_PATCHES[@]}"; do
    git -C "$DXMT_SRC" apply --cached "$patch_file"
  done
  git -C "$DXMT_SRC" write-tree
)"
if git -C "$DXMT_SRC" diff --quiet HEAD --; then
  for patch_file in "${DXMT_PATCHES[@]}"; do
    git -C "$DXMT_SRC" apply "$patch_file"
  done
fi
if ! git -C "$DXMT_SRC" diff --quiet "$expected" --; then
  echo "Unexpected changes in $DXMT_SRC. Preserve it and choose a fresh DXMT_SRC." >&2
  exit 1
fi
git -C "$DXMT_SRC" diff --check HEAD
echo "DXMT $DXMT_TAG source ready: $DXMT_SRC"
