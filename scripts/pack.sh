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

cp -r ak3/. tmp/
rm -rf tmp/.git
zip_name="RMX1921-$VARIANT-$(date +%Y%m%d-%H%M).zip"
(cd tmp && 7za a -mx9 "../dist/$zip_name" . >/dev/null)

# File debug: System.map dan vmlinux (dikompres karena besar)
if [ "${SYMBOLS:-true}" = true ]; then
  for f in System.map vmlinux; do
    [ -f "kernel/out/$f" ] || { echo "::warning::$f $(t "tidak ditemukan" "not found")"; continue; }
    if [ "$f" = vmlinux ]; then
      xz -T0 -c "kernel/out/$f" > "dist/vmlinux-$VARIANT.xz"
    else
      cp "kernel/out/$f" "dist/System.map-$VARIANT"
    fi
  done
fi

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
