#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building lame ${LAME_VERSION}"
echo "============================================================="

if [[ ${LAME_VERSION} =~ [0-9]+\.[0-9]+\.[0-9]+ ]]; then
  # version string is like 3.100.1
  vers=$(basename -- "${LAME_VERSION}")
  base_vers="${filename%.*}"
else
    # version string is like 3.100
  base_vers=$LAME_VERSION
fi

cd "$WORK_DIR/"

if [ ! -f "lame-${LAME_VERSION}.tar.gz" ]; then
    wget -4 "http://downloads.sourceforge.net/project/lame/lame/${base_vers}/lame-${LAME_VERSION}.tar.gz"
fi

tar xzvf "lame-${LAME_VERSION}.tar.gz"
cd "lame-${LAME_VERSION}"
CFLAGS="-fPIC" CXXFLAGS="-fPIC" ./configure --prefix="$DEST_DIR" --enable-nasm --disable-shared --enable-static
make -j"${CPUS}" && make install distclean
sudo ldconfig
echo "lame ${LAME_VERSION} installed successfully"
