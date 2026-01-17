#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building AOM ${AOM_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"
git -C aom pull 2> /dev/null || git clone --depth 1 --branch ${AOM_VERSION} https://aomedia.googlesource.com/aom

mkdir -p aom_build
cd aom_build
which cmake3 && PROG=cmake3 || PROG=cmake
$PROG -G "Unix Makefiles" \
    -DCMAKE_INSTALL_PREFIX="$DEST_DIR" \
    -DCMAKE_C_FLAGS="-fPIC" \
    -DCMAKE_CXX_FLAGS="-fPIC" \
    -DENABLE_SHARED=off \
    -DENABLE_NASM=on \
    -DCONFIG_PIC=1 \
    ../aom
make -j"${CPUS}" && make install
sudo ldconfig

echo "AOM ${AOM_VERSION} installed successfully"
