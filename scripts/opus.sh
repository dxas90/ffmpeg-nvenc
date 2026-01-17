#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"
echo "============================================================="
echo "  Building opus ${OPUS_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"

if [ ! -f "opus-$OPUS_VERSION.tar.gz" ]; then
    wget -4 "http://downloads.xiph.org/releases/opus/opus-$OPUS_VERSION.tar.gz"
fi

tar xzvf "opus-$OPUS_VERSION.tar.gz"
cd "opus-$OPUS_VERSION"
CFLAGS="-fPIC" CXXFLAGS="-fPIC" ./configure --prefix="$DEST_DIR" --disable-shared --enable-static
make -j"${CPUS}" && make install distclean
sudo ldconfig

echo "Opus ${OPUS_VERSION} installed successfully"
