#!/usr/bin/env bash
set -euo pipefail
source scripts/lang.sh
source scripts/config.sh
ROOT=$PWD
mkdir -p logs
export PATH="$ROOT/clang/bin:$PATH"
export CROSS_COMPILE="$ROOT/gcc-64/bin/aarch64-linux-android-"
export CROSS_COMPILE_ARM32="$ROOT/gcc-32/bin/arm-linux-androideabi-"
export KBUILD_BUILD_USER=Petrichor KBUILD_BUILD_HOST=RassyMagenta TZ=Asia/Jakarta
if [ "${USE_CACHE:-true}" = true ]; then
  ccache -M 5G && ccache -z
else
  export CCACHE_DISABLE=1
  echo "$(t "Clean build: ccache dimatikan" "Clean build: ccache disabled")"
fi
cd kernel

kmake() {
  make O=out ARCH=arm64 CC="ccache clang" CLANG_TRIPLE=aarch64-linux-gnu- \
    BRAND_SHOW_FLAG=realme LLVM=1 LLVM_IAS=1 ld-name=lld LD=ld.lld LDFINAL_vmlinux=ld.lld \
    LLVM_AR=llvm-ar LLVM_NM=llvm-nm LLVM_OBJCOPY=llvm-objcopy LLVM_OBJDUMP=llvm-objdump \
    LLVM_STRIP=llvm-strip KCFLAGS=-fmax-errors=0 "$@"
}

echo "::group::Defconfig"
kmake "$DEFCONFIG" 2>&1 | tee "$ROOT/logs/defconfig.log"
# FRAGMENT boleh lebih dari satu, dipisah koma. Digabung urut, yang belakang menimpa.
IFS=', ' read -ra frags <<< "$FRAGMENT"
files=()
for f in "${frags[@]}"; do files+=("arch/arm64/configs/$f"); done
combined=''
if [ ${#files[@]} -gt 0 ]; then
  echo "$(t "Config digabung (urut)" "Merging configs (in order)"): ${frags[*]}"
  ./scripts/kconfig/merge_config.sh -O out/ -m out/.config "${files[@]}" 2>&1 | tee -a "$ROOT/logs/defconfig.log"
  kmake olddefconfig
  # Untuk pengecekan: tiap opsi hanya nilai terakhirnya
  combined="$ROOT/logs/fragments.config"
  for f in "${files[@]}"; do cat "$f"; echo; done | tr -d '\r' | awk '
    match($0, /^(# )?CONFIG_[A-Za-z0-9_]+(=| is not set)/) {
      k = $0; sub(/^# /, "", k); sub(/[= ].*/, "", k); v[k] = $0 }
    END { for (k in v) print v[k] }' | sort > "$combined"
fi
cp out/.config "$ROOT/logs/final.config"
bash "$ROOT/scripts/verify-config.sh" out/.config "$combined" 2>&1 | tee "$ROOT/logs/config-drop.log"
echo "::endgroup::"

echo "::group::Compile"
kmake -j"$(nproc)" 2>&1 | tee "$ROOT/logs/build.log"
if [ "${USE_CACHE:-true}" = true ]; then ccache -s; fi
echo "::endgroup::"

# Tanda tangani modul hanya jika kernel mewajibkannya
if grep -q '^CONFIG_MODULE_SIG_FORCE=y' out/.config; then
  hash=$(sed -n 's/^CONFIG_MODULE_SIG_HASH="\(.*\)"/\1/p' out/.config)
  pem=out/certs/signing_key.pem x509=out/certs/signing_key.x509
  [ -f "$x509" ] || { x509=/tmp/signing_key.x509; openssl x509 -in "$pem" -outform DER -out "$x509"; }
  find out -name '*.ko' -not -path 'out/scripts/*' -not -path 'out/tools/*' \
    -exec out/scripts/sign-file "${hash:-sha512}" "$pem" "$x509" {} \;
fi
