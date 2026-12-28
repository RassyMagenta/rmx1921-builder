#!/usr/bin/env bash
# Buat <nama>.json (format Franco / SmartPack Kernel Manager) dan simpan di branch "ota".
set -euo pipefail
source scripts/lang.sh
zip=$(find dist -name 'RMX1921-*.zip' | head -n1)
[ -n "$zip" ] || { echo "::error::$(t 'ZIP kernel tidak ada' 'Kernel zip not found')"; exit 1; }
repo_url="https://github.com/$GITHUB_REPOSITORY"
raw="https://raw.githubusercontent.com/$GITHUB_REPOSITORY/ota"
work=$(mktemp -d)
git clone -q "${OTA_REMOTE:-https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY.git}" "$work"
git -C "$work" checkout -q ota 2>/dev/null || { git -C "$work" checkout -q --orphan ota; git -C "$work" rm -rqf --ignore-unmatch . ; }

# Versi dari input workflow; kosong = otomatis
version=${CUSTOM_VERSION:-$VARIANT-r$GITHUB_RUN_NUMBER}

# Changelog teks polos: info build, lalu 20 commit sampai commit yang benar-benar dibuild
source scripts/config.sh
slug=${KERNEL_SOURCE#https://github.com/}; slug=${slug%.git}
commit=$(cat dist/kernel-commit.txt)
today=$(TZ=Asia/Jakarta date +%F)
log="$work/$VARIANT-changelog.txt"
printf 'RMX1921 %s %s\nDate: %s\nBranch: %s\nCommit: %s\nFile: %s\n\n' \
  "$VARIANT" "$version" "$today" "$BRANCH" "${commit:0:12}" "${zip##*/}" > "$log"
if commits=$(gh api -X GET "repos/$slug/commits" -f sha="$commit" -F per_page=20 \
  --jq '.[] | "- " + (.commit.message | split("\n")[0])'); then
  echo "$commits" >> "$log"
fi

NAME="RMX1921 $VARIANT" VERSION="$version" \
LINK="$repo_url/releases/download/$TAG/${zip##*/}" LOG="$raw/$VARIANT-changelog.txt" \
DATE=$today SHA1=$(sha1sum "$zip" | cut -d' ' -f1) SUPPORT="${SUPPORT_URL:-$repo_url}" \
python3 - > "$work/$VARIANT.json" <<'JSON'
import json, os
e = os.environ
kernel = {"name": e["NAME"], "version": e["VERSION"], "link": e["LINK"],
          "changelog_url": e["LOG"], "date": e["DATE"], "sha1": e["SHA1"]}
print(json.dumps({"kernel": kernel, "support": {"link": e["SUPPORT"]}}, indent=2))
JSON

# Unduh tanpa login, sama seperti aplikasi. JSON tidak diperbarui kalau link atau checksum salah.
link="$repo_url/releases/download/$TAG/${zip##*/}"
curl -fsSL --retry 5 --retry-delay 5 --retry-all-errors -o "$work.zip" "$link" || {
  echo "::error::$(t "Link OTA tidak bisa diunduh (repo privat?): $link" "OTA link is not downloadable (private repo?): $link")"; exit 1; }
[ "$(sha1sum "$work.zip" | cut -d' ' -f1)" = "$(sha1sum "$zip" | cut -d' ' -f1)" ] || {
  echo "::error::$(t "SHA1 file yang diunduh tidak cocok" "Downloaded file SHA1 mismatch")"; exit 1; }
rm -f "$work.zip"

git -C "$work" add "$VARIANT.json" "$VARIANT-changelog.txt"
git -C "$work" -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com commit -qm "OTA $VARIANT $version"
# Kalau run lain lebih dulu push, susun ulang di atasnya lalu coba lagi
for try in 1 2 3; do
  git -C "$work" push -q origin ota && break
  [ "$try" = 3 ] && exit 1
  git -C "$work" -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com pull -q --rebase origin ota
done
{
  echo "## OTA"
  echo "$(t 'Masukkan URL ini di aplikasi' 'Import this URL in the app'):"
  echo "$raw/$VARIANT.json"
} >> "$GITHUB_STEP_SUMMARY"
