#!/usr/bin/env bash
set -euo pipefail
ROOT=$PWD
OUT=$ROOT/fox/out/target/product/$DEVICE
[ -n "$(compgen -G "$OUT/OrangeFox*.img")" ] || OUT=$OUT/target/product/$DEVICE
img=$(compgen -G "$OUT/OrangeFox*.img" | head -n1) || { echo "::error::Image OrangeFox tidak ada"; exit 1; }
name=$TARGET
if [ "$TARGET" = vendorboot ]; then name=vendor_boot; fi
mkdir -p dist
cp "$img" "dist/$name.img"
for f in "$OUT"/OrangeFox*.zip "$OUT"/ramdisk-recovery.* "$OUT"/obj/PACKAGING/vendor_ramdisk_fragments_intermediates/recovery.*; do
  if [ -f "$f" ]; then cp "$f" dist/; fi
done
if [ "$MAKE_TAR" = true ]; then tar -C dist -cf "dist/$name.tar" "$name.img"; fi
if [ "$INSTALLER" = true ]; then
  curl -fL --retry 3 -o dist/recovery-installer.zip \
    https://github.com/kinguser981/recovery-installer/releases/download/11256427880/recovery-installer.zip
  (cd dist && zip -u recovery-installer.zip "$name.img")
fi

echo "MD5 $name.img: $(md5sum "dist/$name.img" | cut -d' ' -f1)" >> "$GITHUB_STEP_SUMMARY"
# Cek dependency blob, hasilnya hanya informasi
if [ -d "$OUT/recovery/root" ]; then
  cp tools/ldcheck tools/libneeds "$OUT/recovery/root/"
  (cd "$OUT/recovery/root" && python3 ldcheck -p system/lib64:vendor/lib64:system/lib:vendor/lib -d "$BLOB") || echo "::warning::ldcheck melaporkan masalah"
fi
