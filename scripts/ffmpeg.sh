#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Building FFmpeg ${FFMPEG_VERSION}"
echo "============================================================="

cd "$WORK_DIR/"

if [ ! -f  ffmpeg-${FFMPEG_VERSION}.tar.bz2 ]; then
    wget -4 http://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.bz2
fi
tar xjf ffmpeg-${FFMPEG_VERSION}.tar.bz2
if [ ${FFMPEG_VERSION} = "snapshot" ]; then
    cd ffmpeg
else
    cd ffmpeg-${FFMPEG_VERSION}
fi

export PATH="$CUDA_DIR/bin:$PATH"  # ..path to nvcc

# Workaround for CUDA 13+ / glibc compatibility issues
export NVCC_PREPEND_FLAGS='-ccbin /usr/bin/gcc'

# Export PKG_CONFIG_PATH so configure can find all libraries
export PKG_CONFIG_PATH="$DEST_DIR/lib/pkgconfig:$DEST_DIR/lib64/pkgconfig:/usr/lib64/pkgconfig:/usr/lib/pkgconfig"
export LD_LIBRARY_PATH="$DEST_DIR/lib:$DEST_DIR/lib64:$LD_LIBRARY_PATH"

# Note: CUDA 11+ may require specific architecture flags
#   --nvccflags="-gencode arch=compute_30,code=sm_30 -O2" \

./configure \
    --prefix="$DEST_DIR" \
    --bindir="$DEST_DIR/bin" \
    \
    --pkg-config-flags="--static" \
    --extra-cflags="-I $DEST_DIR/include -I $CUDA_DIR/include/" \
    --extra-ldflags="-L $DEST_DIR/lib -L $DEST_DIR/lib64 -L $CUDA_DIR/lib64/" \
    --extra-libs="-lpthread -lm -ldl" \
    --arch=amd64 \
    \
    --enable-static \
    --disable-shared \
    --enable-pic \
    --enable-gpl \
    --enable-gnutls \
    --enable-libaom \
    --enable-libass \
    --enable-libfdk-aac \
    --enable-libfreetype \
    --enable-libmp3lame \
    --enable-libopus \
    --enable-libvorbis \
    --enable-libtheora \
    --enable-libvpx \
    --enable-libx264 \
    --enable-libx265 \
    --extra-ldexeflags=-pie \
    \
    --enable-nonfree \
    --enable-ffnvcodec \
    --enable-nvenc \
    --enable-cuvid \
    \
    --enable-vaapi

make -j"${CPUS}" && make install distclean

retVal=$?
if [ $retVal -ne 0 ]; then
    echo "Error: FFmpeg build failed!"
    if [ -f "$WORK_DIR/ffbuild/config.log" ]; then
        cat "$WORK_DIR/ffbuild/config.log"
    fi
    exit 1
fi

echo "============================================================="
echo "  FFmpeg ${FFMPEG_VERSION} installed successfully"
echo "  Binary location: $DEST_DIR/bin/ffmpeg"
echo "============================================================="
