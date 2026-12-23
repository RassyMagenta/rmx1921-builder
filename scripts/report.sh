#!/usr/bin/env bash
pattern='error:|undefined (reference|symbol)|No rule to make target|\*\*\* '
{
  echo "## ❌ $VARIANT gagal"
  if [ -f logs/build.log ]; then
    echo '```'
    grep -nE -B3 -A3 "$pattern" logs/build.log | head -n 150 | grep . || tail -n 80 logs/build.log
    echo '```'
  else
    echo "Gagal sebelum compile. Buka step yang berwarna merah."
  fi
} >> "$GITHUB_STEP_SUMMARY"
