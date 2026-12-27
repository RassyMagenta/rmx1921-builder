#!/usr/bin/env bash
# Laporan vars OrangeFox: mana yang sudah diset dan mana yang belum. Tidak mengubah apa pun.
set -uo pipefail
ROOT=${ROOT:-$PWD}
source "$ROOT/scripts/lang.sh"
tree="$ROOT/fox/${DEVICE_PATH:-}"
set_list="" unset_list="" old_list=""

# Ambil daftar terbaru dari GitLab. Kalau gagal, pakai tools/ofox-vars.txt saja.
DOC_URL=${DOC_URL:-https://gitlab.com/OrangeFox/infrastructure/doc/-/raw/main/dev/build_vars.md}
list=$(cat "$ROOT/tools/ofox-vars.txt")
doc=$(curl -fsSL --retry 2 --max-time 30 "$DOC_URL" 2>/dev/null | tr -d '\\' || true)
names=$(grep -oE '\b((FOX|OF)_[A-Z0-9_]*[A-Z0-9]|TARGET_DEVICE_ALT|TARGET_ARCH)\b' <<< "$doc" | sort -u || true)
if [ -n "$names" ]; then
  new=$(grep -vxFf <(sed 's/^!//' "$ROOT/tools/ofox-vars.txt") <<< "$names" || true)
  list+=$'\n'"$new"
  source_info="GitLab + tools/ofox-vars.txt"
else
  new=""
  source_info="tools/ofox-vars.txt ($(t 'GitLab gagal diambil' 'could not fetch GitLab'))"
  echo "::warning::$source_info"
fi

while read -r v; do
  [[ -z "$v" || "$v" == \#* ]] && continue
  old=false
  if [[ "$v" == !* ]]; then old=true; v=${v#!}; fi
  value=$(printenv "$v" || true)
  if [ -z "$value" ]; then
    # Vars OF_ juga bisa ditulis di file .mk
    value=$(grep -rhE "^[[:space:]]*(export[[:space:]]+)?$v[[:space:]]*:?=" "$tree" --include='*.mk' 2>/dev/null | tail -n1 | sed -E 's/^[^=]*=[[:space:]]*//')
  fi
  if [ -n "$value" ]; then
    if $old; then old_list+="$v=$value"$'\n'; else set_list+="$v=$value"$'\n'; fi
  elif ! $old; then
    unset_list+="$v"$'\n'
  fi
done <<< "$list"

exports=$(env | grep -E '^(FOX_|OF_|TW_|TARGET_DEVICE|TARGET_ARCH|ALLOW_|LC_ALL)' | sort)

mkdir -p "$ROOT/logs"
{
  echo "$(t 'Sumber daftar' 'List source'): $source_info"
  echo "== $(t 'ADA DI GITLAB, BELUM ADA DI DAFTAR LOKAL' 'IN GITLAB, NOT IN LOCAL LIST')"; echo "$new"
  echo
  echo "== $(t 'SEMUA EXPORT AKTIF SAAT BUILD' 'ALL ACTIVE EXPORTS DURING BUILD')"; echo "$exports"
  echo
  echo "== $(t 'SUDAH DISET' 'SET')"; printf '%s' "$set_list"
  echo; echo "== $(t 'USANG / OTOMATIS, tapi masih diset' 'OBSOLETE / AUTOMATIC, but still set')"; printf '%s' "$old_list"
  echo; echo "== $(t 'BELUM DISET (tidak semuanya perlu)' 'NOT SET (not all are needed)')"; printf '%s' "$unset_list"
} > "$ROOT/logs/ofox-vars.log"

{
  echo "## $(t 'Export aktif saat build' 'Active exports during build')"
  echo '```'; echo "$exports"; echo '```'
  echo "$(t 'Daftar lengkap ada di ofox-vars.log' 'The full list is in ofox-vars.log')"
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
