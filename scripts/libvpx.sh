#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building libvpx ${VPX_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"
git -C libvpx pull 2> /dev/null || git clone --depth 1 --branch ${VPX_VERSION} https://chromium.googlesource.com/webm/libvpx.git
cd libvpx
./configure --prefix="$DEST_DIR" --disable-examples --disable-shared --enable-static --enable-runtime-cpu-detect --enable-vp9 --enable-vp8 \
--enable-postproc --enable-vp9-postproc --enable-multi-res-encoding --enable-webm-io --enable-better-hw-compatibility \
--enable-vp9-highbitdepth --enable-onthefly-bitpacking --enable-realtime-only \
--cpu=native --as=nasm --disable-docs
make -j"${CPUS}" && make install clean
sudo ldconfig

echo "libvpx ${VPX_VERSION} installed successfully"
