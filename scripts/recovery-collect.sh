#!/usr/bin/env bash
# Salin hasil compile ke raw/ supaya job berikutnya tidak perlu compile ulang.
set -euo pipefail
source scripts/lang.sh
OUT=$PWD/fox/out/target/product/$DEVICE
[ -n "$(compgen -G "$OUT/OrangeFox*.img")" ] || OUT=$OUT/target/product/$DEVICE
img=$(compgen -G "$OUT/OrangeFox*.img" | head -n1) || { echo "::error::$(t "Image OrangeFox tidak ada" "OrangeFox image not found")"; exit 1; }
name=$TARGET
if [ "$TARGET" = vendorboot ]; then name=vendor_boot; fi
mkdir -p raw/files
cp "$img" "raw/files/$name.img"
files=("$OUT"/OrangeFox*.zip)
# Ramdisk mentah hanya dibutuhkan untuk build vendorboot
if [ "$TARGET" = vendorboot ]; then
  files+=("$OUT"/ramdisk-recovery.* "$OUT"/obj/PACKAGING/vendor_ramdisk_fragments_intermediates/recovery.*)
fi
for f in "${files[@]}"; do
  if [ -f "$f" ]; then cp "$f" raw/files/; fi
done
if [ -d "$OUT/recovery/root" ]; then tar -C "$OUT/recovery" -cf raw/root.tar root; fi
