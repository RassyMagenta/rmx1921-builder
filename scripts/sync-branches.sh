#!/usr/bin/env bash
# Isi dropdown "Branch" di kernel.yml dengan branch yang ada di source kernel.
set -euo pipefail
source scripts/config.sh
wf=.github/workflows/kernel.yml
heads=$(git ls-remote --heads "${REMOTE:-$KERNEL_SOURCE}")
HEADS="$heads" python3 - "$wf" <<'PY'
import os, re, sys, json
path = sys.argv[1]
text = open(path).read()
branches = sorted(l.split("refs/heads/", 1)[1] for l in os.environ["HEADS"].splitlines() if "refs/heads/" in l)
if not branches:
    sys.exit("Daftar branch kosong, kernel.yml tidak diubah")
block = re.search(r"^      branch:\n(?:        .*\n)+", text, re.M)
if not block:
    sys.exit("Input branch tidak ditemukan di kernel.yml")
# Default lama dipertahankan selama branch-nya masih ada
old = re.search(r"^        default: (.+)$", block[0], re.M)
default = old[1].strip().strip('"') if old else "17KSU"
if default not in branches:
    default = branches[0]
new = ('      branch:\n        description: "Branch"\n        type: choice\n        required: true\n'
       f'        default: {json.dumps(default)}\n        options:\n'
       + "".join(f"          - {json.dumps(b)}\n" for b in branches))
open(path, "w").write(text[:block.start()] + new + text[block.end():])
print(f"{len(branches)} branch: " + ", ".join(branches))
PY
