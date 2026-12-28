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
curl -fL --retry 3 -o clang.tar.gz "$CLANG_URL"
clang_sha=$(sha256sum clang.tar.gz | cut -d' ' -f1)
if [ -n "${CLANG_SHA256:-}" ] && [ "$clang_sha" != "$CLANG_SHA256" ]; then
  echo "error: SHA256 clang tidak cocok: $clang_sha"; exit 1
fi
tar -xzf clang.tar.gz -C clang && rm clang.tar.gz
git clone --depth=1 -b "$GCC_BRANCH" "$GCC64_SOURCE" gcc-64
git clone --depth=1 -b "$GCC_BRANCH" "$GCC32_SOURCE" gcc-32
clang/bin/clang --version
clang/bin/ld.lld --version
# Catat persis apa yang dibuild, supaya build yang bootloop bisa diulang dan dibandingkan
mkdir -p logs
{
  echo "kernel $(git -C kernel rev-parse HEAD)"
  # Baca gitlink dari index: tidak butuh .gitmodules, jadi sisa entri KernelSU tidak menggagalkan build
  git -C kernel ls-files -s | awk '$1 == 160000 { print "submodule", $4, $2 }'
  for d in ak3 gcc-64 gcc-32; do echo "$d $(git -C "$d" rev-parse HEAD)"; done
  echo "clang-sha256 $clang_sha"
} | tee logs/versions.log
echo "::endgroup::"
