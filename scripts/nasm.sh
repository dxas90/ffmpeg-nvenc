#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"
echo "============================================================="
echo "  Building NASM ${NASM_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"

if [ ! -f "nasm-$NASM_VERSION.tar.gz" ]; then
    wget -4 "http://www.nasm.us/pub/nasm/releasebuilds/$NASM_VERSION/nasm-$NASM_VERSION.tar.gz"
fi

tar xzvf "nasm-$NASM_VERSION.tar.gz"
cd "nasm-$NASM_VERSION"
./configure --prefix="$DEST_DIR" --bindir="$DEST_DIR/bin"
make -j"${CPUS}" && make install distclean

echo "NASM ${NASM_VERSION} installed successfully"
