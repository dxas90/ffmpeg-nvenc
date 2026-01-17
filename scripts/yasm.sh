#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building YASM ${YASM_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"

if [ ! -f "yasm-$YASM_VERSION.tar.gz" ]; then
    wget -4 "http://www.tortall.net/projects/yasm/releases/yasm-$YASM_VERSION.tar.gz"
fi

tar xzvf "yasm-$YASM_VERSION.tar.gz"
cd "yasm-$YASM_VERSION/"
./configure --prefix="$DEST_DIR" --bindir="$DEST_DIR/bin"
make -j"${CPUS}" && make install distclean

echo "YASM ${YASM_VERSION} installed successfully"
