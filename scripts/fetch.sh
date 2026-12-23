#!/usr/bin/env bash
set -euo pipefail
source scripts/config.sh
echo "::group::Kernel source ($BRANCH)"
git clone --depth=1 --recursive -b "$BRANCH" "$KERNEL_SOURCE" kernel
git -C kernel log -1 --oneline
echo "::endgroup::"
echo "::group::AnyKernel3"
git clone --depth=1 -b "$AK3_BRANCH" "$AK3_SOURCE" ak3
echo "::endgroup::"
echo "::group::Toolchain"
mkdir clang
curl -fL --retry 3 "$CLANG_URL" | tar -xz -C clang
git clone --depth=1 -b "$GCC_BRANCH" "$GCC64_SOURCE" gcc-64
git clone --depth=1 -b "$GCC_BRANCH" "$GCC32_SOURCE" gcc-32
clang/bin/clang --version
echo "::endgroup::"
