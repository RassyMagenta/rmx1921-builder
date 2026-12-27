#!/usr/bin/env bash
# Terapkan patches/kernel/ dan patches/<branch>/ urut angka. Semua dicoba dulu, baru gagal.
set -euo pipefail
source scripts/lang.sh
ROOT=$PWD
mkdir -p logs
shopt -s nullglob
SRC=${SRC:-kernel}
patches=()
for d in ${PATCH_DIRS:-kernel "$VARIANT"}; do patches+=("$ROOT/patches/$d"/*.patch); done
if [ ${#patches[@]} -eq 0 ]; then
  echo "$(t "Tidak ada patch untuk $VARIANT" "No patches for $VARIANT")" | tee logs/patch.log
  exit 0
fi
# Urutkan menurut angka pada nama file (1, 2, 20, 46)
mapfile -t patches < <(for p in "${patches[@]}"; do printf '%s\t%s\n' "${p##*/}" "$p"; done | sort -t $'\t' -k1,1V | cut -f2-)

ok=0 failed=()
for p in "${patches[@]}"; do
  name=${p#"$ROOT/patches/"}
  echo "== $name" | tee -a logs/patch.log
  if patch -d "$SRC" -p1 --forward --batch < "$p" 2>&1 | tee -a logs/patch.log; then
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
