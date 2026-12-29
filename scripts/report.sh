#!/usr/bin/env bash
# Selalu membuat logs/error.log. Ringkasan ditulis hanya kalau build gagal.
source scripts/lang.sh
mkdir -p logs
pattern='error:|undefined (reference|symbol)|No rule to make target|\*\*\* |curl: \(|fatal:|FAILED|saving rejects|can.t find file to patch|previously applied|Failed to |FAILED:|ninja: build stopped'
grep -nE -B3 -A3 "$pattern" logs/full.log > logs/error.log 2>/dev/null
# Satu file <varian>.log untuk Artifacts, dibuat saat sukses maupun gagal
combine() {
  # Re-run diberi akhiran nomor percobaan supaya nama artifact tidak bentrok
  out="artlog/$VARIANT.log"
  [ "${GITHUB_RUN_ATTEMPT:-1}" -gt 1 ] && out="artlog/$VARIANT-$GITHUB_RUN_ATTEMPT.log"
  mkdir -p artlog
  {
    echo "===== $VARIANT | status: $STATUS ====="
    for f in logs/error.log logs/full.log logs/final.config $(find logs/rej -type f 2>/dev/null | sort); do
      [ -s "$f" ] || continue
      printf '\n===== %s =====\n' "${f#logs/}"
      cat "$f"
    done
  } > "$out"
}
if [ "$STATUS" = success ]; then
  [ -s logs/error.log ] || echo "$(t "Tidak ada error." "No errors.")" > logs/error.log
  combine
  exit 0
fi
[ -s logs/error.log ] || { echo "$(t "Pola error tidak ketemu. 80 baris terakhir:" "No error pattern matched. Last 80 lines:")"; tail -n 80 logs/full.log; } > logs/error.log 2>&1
combine
{
  echo "## ❌ $VARIANT $(t "gagal" "failed")"
  if [ -f logs/patch-gagal.log ]; then
    echo "### $(t "Patch yang perlu diperbaiki" "Patches that need fixing")"
    sed 's/^.*: /- /' logs/patch-gagal.log
  fi
  echo '```'
  head -n 150 logs/error.log
  echo '```'
} >> "$GITHUB_STEP_SUMMARY"
