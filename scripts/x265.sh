#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building x265 ${X265_VERSION}"
echo "============================================================="

cd "${WORK_DIR}/"

#git -C x265_git pull 2> /dev/null || git clone https://bitbucket.org/multicoreware/x265_git
wget -4 -O libx265.tar.bz2 "https://bitbucket.org/multicoreware/x265_git/get/${X265_VERSION}.tar.bz2"

rm -rf ./x265_git || :
mkdir x265_git && tar xjvf ./libx265.tar.bz2 -C x265_git --strip-components 1
cd x265_git/build/linux
cmake -G "Unix Makefiles" -DCMAKE_INSTALL_PREFIX="$DEST_DIR" -DENABLE_SHARED=off ../../source
make -j"${CPUS}" && make install
sudo ldconfig

echo "x265 ${X265_VERSION} installed successfully"
