#!/usr/bin/env bash
# Memastikan branch, config, dan toolchain ada sebelum build.
set -euo pipefail
source scripts/lang.sh
source scripts/config.sh
branch=$BRANCH
# Boleh lebih dari satu file, dipisah koma
IFS=', ' read -ra frags <<< "$FRAGMENT"
git check-ref-format --branch "$branch" >/dev/null || { echo "::error::$(t "Nama branch tidak valid: '$branch'" "Invalid branch name: '$branch'")"; exit 1; }

git ls-remote --exit-code --heads "$KERNEL_SOURCE" "$branch" >/dev/null || { echo "::error::$(t "Branch $branch tidak ada" "Branch $branch not found")"; exit 1; }
git ls-remote --exit-code --heads "$AK3_SOURCE" "$AK3_BRANCH" >/dev/null || { echo "::error::$(t "Branch AnyKernel3 tidak ada" "AnyKernel3 branch not found")"; exit 1; }
curl -fsIL "$CLANG_URL" >/dev/null || { echo "::error::$(t "Link clang mati" "Clang link is dead")"; exit 1; }
raw="${KERNEL_SOURCE%.git}"
raw="${raw/github.com/raw.githubusercontent.com}/$branch/arch/arm64/configs"
for f in $DEFCONFIG "${frags[@]}"; do
  curl -fsI "$raw/$f" >/dev/null || { echo "::error::$(t "$f tidak ada di branch $branch" "$f not found in branch $branch")"; exit 1; }
done

echo "name=${branch//\//-}" >> "$GITHUB_OUTPUT"
echo "$(t "Siap build" "Ready to build"): branch=$branch fragment=${frags[*]:-$(t "tidak ada" "none")}"
