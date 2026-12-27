#!/usr/bin/env bash
set -euo pipefail
source scripts/lang.sh
name=$TARGET
if [ "$TARGET" = vendorboot ]; then name=vendor_boot; fi
mkdir -p dist
cp raw/files/* dist/
if [ "$MAKE_TAR" = true ]; then tar -C dist -cf "dist/$name.tar" "$name.img"; fi
if [ "$INSTALLER" = true ]; then
  curl -fL --retry 3 -o dist/recovery-installer.zip \
    https://github.com/kinguser981/recovery-installer/releases/download/11256427880/recovery-installer.zip
  (cd dist && zip -u recovery-installer.zip "$name.img")
fi
echo "MD5 $name.img: $(md5sum "dist/$name.img" | cut -d' ' -f1)" >> "$GITHUB_STEP_SUMMARY"

# Cek dependency blob, hasilnya hanya informasi
if [ -f raw/root.tar ]; then
  tar -C raw -xf raw/root.tar
  cp tools/ldcheck tools/libneeds raw/root/
  (cd raw/root && python3 ldcheck -p system/lib64:vendor/lib64:system/lib:vendor/lib -d "$BLOB") || echo "::warning::$(t "ldcheck melaporkan masalah" "ldcheck reported problems")"
fi
