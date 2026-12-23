#!/usr/bin/env bash
# Menentukan isi tiap varian, lalu memastikan semua sumbernya ada.
set -euo pipefail
source scripts/config.sh
branch=$1 fragment="" gendtb=false
case "$1" in
  17KSU-merge) branch=17KSU fragment=petrichor.config gendtb=true ;;
  16KSU-merge) branch=16KSU fragment=merger.config gendtb=true ;;
  17KSU|17-bpf|16KSU|clean) ;;
  *) echo "::error::Varian tidak dikenal: $1"; exit 1 ;;
esac

git ls-remote --exit-code --heads "$KERNEL_SOURCE" "$branch" >/dev/null || { echo "::error::Branch $branch tidak ada"; exit 1; }
git ls-remote --exit-code --heads "$AK3_SOURCE" "$AK3_BRANCH" >/dev/null || { echo "::error::Branch AnyKernel3 tidak ada"; exit 1; }
curl -fsIL "$CLANG_URL" >/dev/null || { echo "::error::Link clang mati"; exit 1; }
raw="${KERNEL_SOURCE%.git}"
raw="${raw/github.com/raw.githubusercontent.com}/$branch/arch/arm64/configs"
for f in $DEFCONFIG $fragment; do
  curl -fsI "$raw/$f" >/dev/null || { echo "::error::$f tidak ada di branch $branch"; exit 1; }
done

printf 'branch=%s\nfragment=%s\ngendtb=%s\n' "$branch" "$fragment" "$gendtb" >> "$GITHUB_OUTPUT"
echo "Varian $1: branch=$branch fragment=${fragment:-tidak ada} dtb=$gendtb"
