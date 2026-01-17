#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Installing NVIDIA Codec Headers ${NV_CODEC_HEADERS}"
echo "============================================================="

cd "$WORK_DIR/"
git -C nv-codec-headers pull 2> /dev/null || git clone --depth 1 --branch ${NV_CODEC_HEADERS} https://git.videolan.org/git/ffmpeg/nv-codec-headers.git
cd nv-codec-headers

make
make install PREFIX="$DEST_DIR"

echo "NVIDIA Codec Headers ${NV_CODEC_HEADERS} installed successfully"
