#!/usr/bin/env bash
# Terapkan patches/kernel/<branch>/ urut nomor. Semua dicoba dulu, baru gagal.
set -euo pipefail
source scripts/lang.sh
ROOT=$PWD
mkdir -p logs
shopt -s nullglob
SRC=${SRC:-kernel}
patches=()
if [ "${USE_PATCH:-Ya}" = Tidak ]; then
  echo "$(t "Patch dimatikan, source dibiarkan bersih" "Patching disabled, source left clean")" | tee logs/patch.log
  exit 0
fi
# Patch yang salah tempat tidak diterapkan, beri tahu supaya tidak terlewat
if [ -z "${PATCH_DIRS:-}" ] && compgen -G "$ROOT/patches/kernel/*.patch" >/dev/null; then
  echo "::warning::$(t "Patch langsung di patches/kernel/ diabaikan, pindahkan ke folder branch" "Patches directly in patches/kernel/ are ignored, move them into a branch folder")"
fi
for d in ${PATCH_DIRS:-"kernel/$VARIANT"}; do patches+=("$ROOT/patches/$d"/*.patch); done
if [ ${#patches[@]} -eq 0 ]; then
  echo "$(t "Tidak ada patch untuk $VARIANT" "No patches for $VARIANT")" | tee logs/patch.log
  exit 0
fi
# Urutan: nomor di awal nama (0001 = 1). Nomor sama: format-patch (4 digit) dulu, baru nomor biasa.
# Nama tanpa nomor dijalankan paling akhir.
sort_key() {
  local name=${1##*/} num=999999 fmt=1
  if [[ $name =~ ^([0-9]+) ]]; then
    num=$((10#${BASH_REMATCH[1]}))
    [ ${#BASH_REMATCH[1]} -ne 4 ] || fmt=0
  fi
  printf '%s\t%s\t%s\t%s\n' "$num" "$fmt" "$name" "$1"
}
mapfile -t patches < <(for p in "${patches[@]}"; do sort_key "$p"; done | sort -t $'\t' -k1,1n -k2,2n -k3,3V | cut -f4-)

ok=0 failed=()
for p in "${patches[@]}"; do
  name=${p#"$ROOT/patches/"}
  echo "== $name" | tee -a logs/patch.log
  if patch -d "$SRC" -p1 --forward --batch --fuzz=0 < "$p" 2>&1 | tee -a logs/patch.log; then
    ok=$((ok + 1))
    continue
  fi
  failed+=("$name")
  # .rej dipisah per patch supaya tidak saling menimpa
  dest="$ROOT/logs/rej/${name//\//-}"
  mkdir -p "$dest"
  (cd "$SRC" && find . -name '*.rej' -exec cp --parents {} "$dest/" \; -delete)
done

echo "$(t "Patch berhasil" "Patches applied"): $ok / ${#patches[@]}" | tee -a logs/patch.log
[ ${#failed[@]} -eq 0 ] && exit 0

printf "error: $(t 'patch gagal' 'patch failed'): %s\n" "${failed[@]}" | tee logs/patch-gagal.log | tee -a logs/patch.log
(cd logs && zip -qr rej.zip rej) || true
exit 1
