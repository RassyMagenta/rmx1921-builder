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
git -C "$work" checkout -q ota 2>/dev/null || { git -C "$work" checkout -q --orphan ota; git -C "$work" rm -rqf . ; }

# Changelog: 20 commit terakhir branch kernel
source scripts/config.sh
slug=${KERNEL_SOURCE#https://github.com/}; slug=${slug%.git}
gh api -X GET "repos/$slug/commits" -f sha="$BRANCH" -F per_page=20 \
  --jq '.[] | "- " + (.commit.message | split("\n")[0])' > "$work/$VARIANT-changelog.txt" \
  || echo "Kernel branch: $BRANCH" > "$work/$VARIANT-changelog.txt"

NAME="RMX1921 $VARIANT" VERSION="$VARIANT-r$GITHUB_RUN_NUMBER" \
LINK="$repo_url/releases/download/$TAG/${zip##*/}" LOG="$raw/$VARIANT-changelog.txt" \
DATE=$(TZ=Asia/Jakarta date +%F) SHA1=$(sha1sum "$zip" | cut -d' ' -f1) SUPPORT="$repo_url" \
python3 - > "$work/$VARIANT.json" <<'JSON'
import json, os
e = os.environ
kernel = {"name": e["NAME"], "version": e["VERSION"], "link": e["LINK"],
          "changelog_url": e["LOG"], "date": e["DATE"], "sha1": e["SHA1"]}
print(json.dumps({"kernel": kernel, "support": {"link": e["SUPPORT"]}}, indent=2))
JSON

git -C "$work" add "$VARIANT.json" "$VARIANT-changelog.txt"
git -C "$work" -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com commit -qm "OTA $VARIANT r$GITHUB_RUN_NUMBER"
git -C "$work" push -q origin ota
{
  echo "## OTA"
  echo "$(t 'Masukkan URL ini di aplikasi' 'Import this URL in the app'):"
  echo "$raw/$VARIANT.json"
} >> "$GITHUB_STEP_SUMMARY"
