#!/usr/bin/env bash
# Buat <nama>.json (format Franco / SmartPack Kernel Manager) dan simpan di branch "ota".
set -euo pipefail
source scripts/lang.sh
zip=$(find dist -name 'RMX1921-*.zip' | head -n1)
[ -n "$zip" ] || { echo "::error::$(t 'ZIP kernel tidak ada' 'Kernel zip not found')"; exit 1; }
repo_url="https://github.com/$GITHUB_REPOSITORY"
raw="https://raw.githubusercontent.com/$GITHUB_REPOSITORY/ota"
work=$(mktemp -d)
new=$(mktemp -d)

# Versi dari input workflow; kosong = otomatis
version=${CUSTOM_VERSION:-$VARIANT-r$GITHUB_RUN_NUMBER}

# Changelog teks polos: info build, lalu 20 commit sampai commit yang benar-benar dibuild
source scripts/config.sh
slug=${KERNEL_SOURCE#https://github.com/}; slug=${slug%.git}
commit=$(cat dist/kernel-commit.txt)
today=$(TZ=Asia/Jakarta date +%F)
log="$new/$VARIANT-changelog.txt"
printf 'RMX1921 %s %s\nDate: %s\nBranch: %s\nCommit: %s\nFile: %s\n\n' \
  "$VARIANT" "$version" "$today" "$BRANCH" "${commit:0:12}" "${zip##*/}" > "$log"
if commits=$(gh api -X GET "repos/$slug/commits" -f sha="$commit" -F per_page=20 \
  --jq '.[] | "- " + (.commit.message | split("\n")[0])'); then
  echo "$commits" >> "$log"
fi

NAME="RMX1921 $VARIANT" VERSION="$version" \
LINK="$repo_url/releases/download/$TAG/${zip##*/}" LOG="$raw/$VARIANT-changelog.txt" \
DATE=$today SHA1=$(sha1sum "$zip" | cut -d' ' -f1) SUPPORT="${SUPPORT_URL:-$repo_url}" \
python3 - > "$new/$VARIANT.json" <<'JSON'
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

# Branch ota selalu berisi SATU commit tanpa parent, jadi history tidak menumpuk.
# File varian lain ikut dibawa. Kalau run lain push lebih dulu, lease menolak dan diulang.
remote=${OTA_REMOTE:-https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY.git}
for try in 1 2 3; do
  rm -rf "$work"
  git init -q "$work"
  git -C "$work" remote add origin "$remote"
  old=$(git -C "$work" ls-remote origin refs/heads/ota | cut -f1)
  if [ -n "$old" ]; then
    git -C "$work" fetch -q --depth 1 origin ota
    old=$(git -C "$work" rev-parse FETCH_HEAD)
    git -C "$work" read-tree FETCH_HEAD
    git -C "$work" checkout-index -a
  fi
  cp "$new"/* "$work"/
  git -C "$work" add "$VARIANT.json" "$VARIANT-changelog.txt"
  tree=$(git -C "$work" write-tree)
  commit_ota=$(git -C "$work" -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com commit-tree "$tree" -m "OTA $VARIANT $version")
  git -C "$work" push -q --force-with-lease="refs/heads/ota:$old" origin "$commit_ota:refs/heads/ota" && break
  [ "$try" = 3 ] && exit 1
  sleep 5
done
{
  echo "## OTA"
  echo "$(t 'Masukkan URL ini di aplikasi' 'Import this URL in the app'):"
  echo "$raw/$VARIANT.json"
} >> "$GITHUB_STEP_SUMMARY"
