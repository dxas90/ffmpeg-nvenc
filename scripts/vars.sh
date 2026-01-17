#!/bin/bash
set -e

# Detect Linux distribution and package manager
detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        DISTRO=$ID
        DISTRO_VERSION=$VERSION_ID
    elif [ -f /etc/redhat-release ]; then
        DISTRO="rhel"
    elif [ -f /etc/arch-release ]; then
        DISTRO="arch"
    else
        DISTRO="unknown"
    fi

    # Detect package manager
    if command -v apt-get &> /dev/null; then
        PKG_MANAGER="apt"
    elif command -v dnf &> /dev/null; then
        PKG_MANAGER="dnf"
    elif command -v yum &> /dev/null; then
        PKG_MANAGER="yum"
    elif command -v pacman &> /dev/null; then
        PKG_MANAGER="pacman"
    elif command -v zypper &> /dev/null; then
        PKG_MANAGER="zypper"
    else
        echo "Error: No supported package manager found"
        exit 1
    fi

    echo "Detected: $DISTRO (package manager: $PKG_MANAGER)"
}

# Install packages based on detected package manager
install_packages() {
    local packages=("$@")

    case $PKG_MANAGER in
        apt)
            sudo apt-get update
            sudo apt-get -y install "${packages[@]}"
            ;;
        dnf)
            sudo dnf -y install "${packages[@]}"
            ;;
        yum)
            sudo yum -y install "${packages[@]}"
            ;;
        pacman)
            sudo pacman -Sy --noconfirm "${packages[@]}"
            ;;
        zypper)
            sudo zypper -n install "${packages[@]}"
            ;;
        *)
            echo "Error: Unsupported package manager: $PKG_MANAGER"
            exit 1
            ;;
    esac
}

NASM_VERSION="2.16.03"    # https://www.nasm.us/pub/nasm/releasebuilds/
YASM_VERSION="1.3.0"      # http://www.tortall.net/projects/yasm/releases/

# https://code.videolan.org/videolan/x264/
# x264 is currently build from the HEAD of stable/master branch since the git repo does not have version tags
X264_BRANCH="master"      # master || stable

X265_VERSION="4.1"        # https://bitbucket.org/multicoreware/x265_git/downloads/?tab=tags
VPX_VERSION="v1.15.2"      # https://chromium.googlesource.com/webm/libvpx
FDK_AAC_VERSION="v2.0.3"  # https://github.com/mstorsjo/fdk-aac
LAME_VERSION="3.100"      # https://sourceforge.net/projects/lame/files/lame/
OPUS_VERSION="1.6.1"      # https://ftp.osuosl.org/pub/xiph/releases/opus/
AOM_VERSION="v3.13.1"      # https://aomedia.googlesource.com/aom
FFMPEG_VERSION="8.0.1"    # http://ffmpeg.org/releases/
#FFMPEG_VERSION="snapshot"    # http://ffmpeg.org/releases/

## Nvidia
CUDA_DIR="/usr/local/cuda"
NV_CODEC_HEADERS="n13.0.19.0" # https://git.videolan.org/?p=ffmpeg/nv-codec-headers.git;a=tags

#### PKG vars
PKG_VERSION="${FFMPEG_VERSION}-1-codec-api-11"
if [ ${FFMPEG_VERSION} = "snapshot" ]; then
    PKG_VERSION="7.1.snapshot-1-codec-api-11"
fi
MAINTAINER="Daniel Ramirez"
MAIL=""
WEB="http://github.com/dxas90"

# Validation
VALIDATE_CUDA="false"

#### Build vars
WORK_DIR="/tmp/sources"
DEST_DIR="/usr/local"

CPUS=`nproc`

mkdir -p "$WORK_DIR" "$DEST_DIR" "$DEST_DIR/bin"
export PATH="$DEST_DIR/bin:$PATH"
