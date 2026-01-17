#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "============================================================="
echo "  FFmpeg Static Build with NVENC Support"
echo "  This will build FFmpeg with all codecs statically linked"
echo "  (except NVIDIA libraries which remain dynamic)"
echo "============================================================="
echo ""

# Confirm with user
read -p "This will install system dependencies. Continue? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 1
fi

# Track build time
START_TIME=$(date +%s)

# Step 1: Install system dependencies
echo ""
echo "Step 1/11: Installing system dependencies..."
./dependencies.sh

# Configure library paths
if ! grep -q "/usr/local/lib" /etc/ld.so.conf.d/usr-local.conf 2>/dev/null; then
    echo "/usr/local/lib" | sudo tee /etc/ld.so.conf.d/usr-local.conf > /dev/null
    sudo ldconfig
fi

# Step 2: Install NVIDIA CUDA SDK
echo ""
echo "Step 2/11: Installing NVIDIA CUDA SDK..."
./nv-cuda-sdk.sh

# Step 3: Build NASM
echo ""
echo "Step 3/11: Building NASM..."
./nasm.sh

# Step 4: Build YASM
echo ""
echo "Step 4/11: Building YASM..."
./yasm.sh

# Step 5: Install NVIDIA Codec Headers
echo ""
echo "Step 5/11: Installing NVIDIA Codec Headers..."
./nv-codec-header.sh

# Step 6: Build x264
echo ""
echo "Step 6/11: Building x264..."
./x264.sh

# Step 7: Build x265
echo ""
echo "Step 7/11: Building x265..."
./x265.sh

# Step 8: Build libvpx
echo ""
echo "Step 8/11: Building libvpx..."
./libvpx.sh

# Step 9: Build audio codecs
echo ""
echo "Step 9/11: Building audio codecs (opus, lame, fdk-aac)..."
./opus.sh
./lame.sh
./libfdk-aac.sh

# Step 10: Build AOM
echo ""
echo "Step 10/11: Building AOM (AV1)..."
./aom.sh

# Step 11: Build FFmpeg
echo ""
echo "Step 11/11: Building FFmpeg..."
./ffmpeg.sh

# Calculate build time
END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))
MINUTES=$((ELAPSED / 60))
SECONDS=$((ELAPSED % 60))

echo ""
echo "============================================================="
echo "  Build completed successfully!"
echo "  Time elapsed: ${MINUTES}m ${SECONDS}s"
echo "============================================================="
echo ""
echo "FFmpeg binary location: $DEST_DIR/bin/ffmpeg"
echo ""
echo "Running validation tests..."
./validation.sh

echo ""
echo "============================================================="
echo "  All done! You can now use FFmpeg with:"
echo "  $DEST_DIR/bin/ffmpeg"
echo ""
echo "  To check encoders:"
echo "  $DEST_DIR/bin/ffmpeg -encoders | grep nvenc"
echo ""
echo "  To check hardware acceleration:"
echo "  $DEST_DIR/bin/ffmpeg -hwaccels"
echo "============================================================="
