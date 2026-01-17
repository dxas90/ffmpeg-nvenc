#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building libfdk-aac ${FDK_AAC_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"
git -C fdk-aac pull 2> /dev/null || git clone --depth 1 --branch ${FDK_AAC_VERSION} https://github.com/mstorsjo/fdk-aac.git
cd fdk-aac
autoreconf -fiv
CFLAGS="-fPIC" CXXFLAGS="-fPIC" ./configure --prefix="$DEST_DIR" --disable-shared --enable-static
make -j"${CPUS}" && make install
sudo ldconfig

echo "libfdk-aac ${FDK_AAC_VERSION} installed successfully"
