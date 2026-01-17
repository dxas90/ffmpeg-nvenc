#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Validating FFmpeg build"
echo "============================================================="

function assert_string {
  local base="$1"
  local pattern="$2"

  if [[ $base == *"$pattern"* ]]; then
      echo "✓ $pattern found"
      return 0
  else
      echo "✗ $pattern NOT found"
      return 1
  fi
}

# Check if ffmpeg binary exists
if [ ! -f "$DEST_DIR/bin/ffmpeg" ]; then
    echo "Error: FFmpeg binary not found at $DEST_DIR/bin/ffmpeg"
    exit 1
fi

cd "$DEST_DIR/bin"

echo ""
echo "Checking codec support..."
echo "-----------------------------------"

# Check x264 is present
r=$(./ffmpeg -hide_banner -codecs 2>/dev/null | grep x264 || true)
assert_string "$r" "libx264" || exit 1

# Check x265 is present
r=$(./ffmpeg -hide_banner -codecs 2>/dev/null | grep x265 || true)
assert_string "$r" "libx265" || exit 1

# Check VP8/VP9 is present
r=$(./ffmpeg -hide_banner -codecs 2>/dev/null | grep -E "vp8|vp9" || true)
assert_string "$r" "libvpx" || echo "Warning: libvpx not found"

# Check AOM is present
r=$(./ffmpeg -hide_banner -codecs 2>/dev/null | grep -E "av1|libaom" || true)
assert_string "$r" "libaom" || echo "Warning: libaom not found"

echo ""
echo "Checking encoder support..."
echo "-----------------------------------"

# Check hevc_nvenc is present
r=$(./ffmpeg -hide_banner -encoders 2>/dev/null | grep hevc_nvenc || true)
assert_string "$r" "hevc_nvenc" || echo "Warning: hevc_nvenc not found (NVIDIA driver may not be loaded)"

# Check h264_nvenc is present
r=$(./ffmpeg -hide_banner -encoders 2>/dev/null | grep h264_nvenc || true)
assert_string "$r" "h264_nvenc" || echo "Warning: h264_nvenc not found (NVIDIA driver may not be loaded)"

# Check hevc_vaapi is present
r=$(./ffmpeg -hide_banner -encoders 2>/dev/null | grep hevc_vaapi || true)
assert_string "$r" "hevc_vaapi" || echo "Warning: hevc_vaapi not found (VAAPI may not be available)"

echo ""
echo "Checking FFmpeg version..."
echo "-----------------------------------"
./ffmpeg -version | head -n 1

# CUDA validation
SAMPLE_URL="https://sample-videos.com/video123/mp4/720/big_buck_bunny_720p_1mb.mp4"
SAMPLE="/tmp/sample.mp4"

if [ "${VALIDATE_CUDA}" == "true" ]; then
    echo ""
    echo "Running CUDA encoding test..."
    echo "-----------------------------------"

    if [ ! -f ${SAMPLE} ]; then
        echo "Downloading sample video..."
        wget -4 -O ${SAMPLE} "${SAMPLE_URL}" || {
            echo "Warning: Could not download sample video, skipping CUDA test"
            exit 0
        }
    fi

    if [ ! -f ${SAMPLE} ]; then
        echo "Error: Sample video not found"
        exit 1
    fi

    echo "Testing CUDA hardware acceleration..."
    "$DEST_DIR/bin/ffmpeg" -y -vsync 0 -hwaccel cuda -hwaccel_output_format cuda \
        -i ${SAMPLE} -c:a copy -c:v h264_nvenc -b:v 5M /tmp/output1.mp4 2>&1 || {
        echo "Warning: CUDA encoding test failed. This is normal if NVIDIA drivers are not loaded."
        echo "The FFmpeg binary will still work for software encoding."
    }

    if [ -f /tmp/output1.mp4 ]; then
        echo "✓ CUDA encoding test successful"
        rm -f /tmp/output1.mp4
    fi
else
    echo ""
    echo "Skipping CUDA validation (VALIDATE_CUDA=false)"
    echo "To enable CUDA validation, set VALIDATE_CUDA=true in vars.sh"
fi

echo ""
echo "============================================================="
echo "  Validation completed successfully!"
echo "============================================================="
