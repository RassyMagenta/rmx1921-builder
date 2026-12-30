#!/usr/bin/env bash
set -euo pipefail
source scripts/lang.sh
ROOT=$PWD
BOOT=$ROOT/kernel/out/arch/arm64/boot
mkdir -p dist tmp

image=""
for f in Image.gz-dtb Image.gz Image; do
  if [ -f "$BOOT/$f" ]; then image=$f; break; fi
done
[ -n "$image" ] || { echo "::error::$(t "Image kernel tidak ditemukan" "Kernel image not found")"; exit 1; }
cp "$BOOT/$image" tmp/
if [ -f "$BOOT/dtbo.img" ]; then cp "$BOOT/dtbo.img" tmp/; fi

if [ -f "$BOOT/dtb.img" ]; then cp "$BOOT/dtb.img" tmp/dtb
elif [ -f "$BOOT/dtb" ]; then cp "$BOOT/dtb" tmp/dtb
elif [ "$GENDTB" = true ]; then
  shopt -s nullglob
  dtbs=("$BOOT"/dts/qcom/*.dtb)
  [ ${#dtbs[@]} -gt 0 ] || dtbs=("$BOOT"/dts/vendor/qcom/*.dtb)
  [ ${#dtbs[@]} -gt 0 ] || { echo "::error::$(t "DTB qcom tidak ditemukan" "qcom DTB not found")"; exit 1; }
  cat "${dtbs[@]}" > tmp/dtb
fi

# Image tanpa DTB hampir pasti tidak boot, jangan sampai terpaket
if [ "$image" != Image.gz-dtb ] && [ ! -f tmp/dtb ]; then
  echo "::error::$(t "$image tidak membawa DTB. Centang opsi dtb" "$image has no DTB. Enable the dtb option")"; exit 1
fi

cp -r ak3/. tmp/
rm -rf tmp/.git
zip_name="RMX1921-$VARIANT-$(date +%Y%m%d-%H%M).zip"
(cd tmp && zip -qr9 "../dist/$zip_name" .)

git -C kernel rev-parse HEAD > dist/kernel-commit.txt

# File debugging, dirilis terpisah: System.map apa adanya, vmlinux dikompres xz
for f in vmlinux System.map; do
  [ -f "kernel/out/$f" ] || { echo "::error::$(t "$f tidak ditemukan" "$f not found")"; exit 1; }
done
cp kernel/out/System.map dist/System.map
echo "$(t "Mengompres vmlinux (xz)..." "Compressing vmlinux (xz)...")"
xz -9 -T0 -c kernel/out/vmlinux > dist/vmlinux.xz

# Modul .ko dipaket terpisah, kalau ada
(cd kernel/out && find . -name '*.ko' -not -path './scripts/*' -not -path './tools/*' > "$ROOT/logs/modules.txt")
if [ -s logs/modules.txt ]; then
  (cd kernel/out && zip -q "$ROOT/dist/modules.zip" -@ < "$ROOT/logs/modules.txt")
fi

{
  echo "## ✅ $VARIANT $(t "sukses" "succeeded")"
  echo "| Info | $(t "Nilai" "Value") |"
  echo "|---|---|"
  echo "| Branch | $BRANCH |"
  echo "| Commit | $(git -C kernel rev-parse --short HEAD) |"
  echo "| Image | $image |"
  echo "| File | $zip_name |"
  echo "| SHA256 | $(sha256sum "dist/$zip_name" | cut -d' ' -f1) |"
} >> "$GITHUB_STEP_SUMMARY"
