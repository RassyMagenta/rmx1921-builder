#!/usr/bin/env bash
set -eo pipefail
export ROOT=$PWD
cd fox
export ALLOW_MISSING_DEPENDENCIES=true
set +e +o pipefail
source build/envsetup.sh
set -eo pipefail
prefix=twrp goals=(adbd "${TARGET}image")
if [ "$BRANCH" = 14.1 ]; then prefix=omni goals=("${TARGET}image"); fi
lunch "${prefix}_${DEVICE}-eng"
bash "$ROOT/scripts/ofox-vars.sh" || true
make clean
mka "${goals[@]}"
