#!/usr/bin/env bash
set -euo pipefail
echo "::group::Install paket"
sudo apt-get update
sudo apt-get install -y git ccache bc bison flex build-essential zip unzip curl cpio lz4 liblz4-tool \
  zstd p7zip-full device-tree-compiler libssl-dev zlib1g-dev libxml2-utils g++-multilib \
  libc6-dev-i386 lib32z-dev libtinfo5 python3
echo "::endgroup::"
sudo ln -sfn /usr/bin/python3 /usr/bin/python

# mkdtimg dipakai kernel saat membuat dtbo.img
mkdir -p mkdtbo
curl -fL --retry 3 https://android.googlesource.com/platform/system/libufdt/+archive/refs/heads/main/utils/src.tar.gz | tar -xz -C mkdtbo
chmod +x mkdtbo/mkdtboimg.py
sudo ln -sfn "$PWD/mkdtbo/mkdtboimg.py" /usr/bin/mkdtboimg
sudo ln -sfn "$PWD/mkdtbo/mkdtboimg.py" /usr/bin/mkdtimg
