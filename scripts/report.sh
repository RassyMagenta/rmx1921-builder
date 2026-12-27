#!/usr/bin/env bash
# Selalu membuat logs/error.log. Ringkasan ditulis hanya kalau build gagal.
source scripts/lang.sh
mkdir -p logs
pattern='error:|undefined (reference|symbol)|No rule to make target|\*\*\* |curl: \(|fatal:|FAILED|saving rejects|can.t find file to patch|previously applied|Failed to |FAILED:|ninja: build stopped'
grep -nE -B3 -A3 "$pattern" logs/full.log > logs/error.log 2>/dev/null
if [ "$STATUS" = success ]; then
  [ -s logs/error.log ] || echo "$(t "Tidak ada error." "No errors.")" > logs/error.log
  exit 0
fi
[ -s logs/error.log ] || { echo "$(t "Pola error tidak ketemu. 80 baris terakhir:" "No error pattern matched. Last 80 lines:")"; tail -n 80 logs/full.log; } > logs/error.log 2>&1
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
