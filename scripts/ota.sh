#!/usr/bin/env bash
# Buat <nama>.json (format Franco / SmartPack Kernel Manager) dan simpan di branch "<varian>-ota".
set -euo pipefail
source scripts/lang.sh
zip=$(find dist -name 'RMX1921-*.zip' | head -n1)
[ -n "$zip" ] || { echo "::error::$(t 'ZIP kernel tidak ada' 'Kernel zip not found')"; exit 1; }
repo_url="https://github.com/$GITHUB_REPOSITORY"
ota_branch="$VARIANT-ota"
raw="https://raw.githubusercontent.com/$GITHUB_REPOSITORY/$ota_branch"
work=$(mktemp -d)
git init -q "$work"

# Versi dari input workflow; kosong = otomatis
version=${CUSTOM_VERSION:-$VARIANT-r$GITHUB_RUN_NUMBER}

# Changelog teks polos: info build, lalu 20 commit sampai commit yang benar-benar dibuild
source scripts/config.sh
slug=${KERNEL_SOURCE#https://github.com/}; slug=${slug%.git}
commit=$(cat dist/kernel-commit.txt)
today=$(TZ=Asia/Jakarta date +%F)
log="$work/$VARIANT-changelog.txt"
# Aplikasi menggabung baris berurutan, jadi info dibuat daftar dan bagian dipisah baris kosong
printf 'RMX1921 %s\n\n- Version: %s\n- Date: %s\n- Branch: %s\n- Commit: %s\n- File: %s\n\nChanges:\n\n' \
  "$VARIANT" "$version" "$today" "$BRANCH" "${commit:0:12}" "${zip##*/}" > "$log"
if commits=$(gh api -X GET "repos/$slug/commits" -f sha="$commit" -F per_page=20 \
  --jq '.[] | "- " + (.commit.message | split("\n")[0])'); then
  echo "$commits" >> "$log"
fi

# Daftar patch yang dipasang (hanya kalau Patch = Ya). Urutannya sama dengan patch.sh.
if [ "${USE_PATCH:-Tidak}" = Ya ]; then
  python3 - "patches/kernel/$VARIANT" >> "$log" <<'PY'
import sys, re, glob, os, email, email.header
def key(path):
    name = os.path.basename(path)
    m = re.match(r"\d+", name)
    return (int(m[0]) if m else 999999, 0 if m and len(m[0]) == 4 else 1, name)
files = sorted(glob.glob(sys.argv[1] + "/*.patch"), key=key)
if files:
    print("\nAdded patches:\n")
for path in files:
    with open(path, errors="replace") as f:
        subject = email.message_from_string(f.read()).get("Subject")
    if subject:
        title = str(email.header.make_header(email.header.decode_header(subject)))
        title = re.sub(r"^\[PATCH[^]]*\]\s*", "", " ".join(title.split()))
    else:
        title = re.sub(r"^\d+[.-]|\.patch$", "", os.path.basename(path))
    print("- " + title)
PY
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

# Tiap varian punya branch sendiri berisi SATU commit. Commit baru menimpa yang lama
# (hasilnya sama dengan commit --amend + push -f, tanpa perlu clone dulu).
remote=${OTA_REMOTE:-https://x-access-token:$GH_TOKEN@github.com/$GITHUB_REPOSITORY.git}
git -C "$work" add "$VARIANT.json" "$VARIANT-changelog.txt"
git -C "$work" -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com commit -qm "OTA $VARIANT $version"
git -C "$work" push -qf "$remote" "HEAD:refs/heads/$ota_branch"
{
  echo "## OTA"
  echo "$(t 'Masukkan URL ini di aplikasi' 'Import this URL in the app'):"
  echo "$raw/$VARIANT.json"
} >> "$GITHUB_STEP_SUMMARY"
