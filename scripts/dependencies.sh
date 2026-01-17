#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Installing build dependencies"
echo "============================================================="

# Detect distribution and package manager
detect_distro

# Define common packages for all distributions
COMMON_BUILD_TOOLS="wget git make cmake autoconf automake libtool patch pkg-config python3"

case $PKG_MANAGER in
    apt)
        echo "Installing dependencies for Debian/Ubuntu..."
        install_packages \
            wget unzip bzip2 autoconf automake libtool patch make cmake git \
            build-essential pkg-config python3 libnuma-dev bash-completion gnutls-bin \
            libfreetype6-dev libass-dev \
            libxcb1-dev libxcb-shm0-dev libxcb-xfixes0-dev libxcb-xinerama0-dev libxcb-shape0-dev \
            libunistring-dev libgnutls28-dev libtheora-dev libvorbis-dev \
            libopenjp2-7-dev libvdpau-dev libva-dev libdrm-dev
        ;;

    dnf|yum)
        echo "Installing dependencies for RHEL/Fedora/CentOS..."
        install_packages \
            wget unzip bzip2 autoconf automake libtool patch make cmake git \
            gcc gcc-c++ kernel-devel numactl-devel bash-completion gnutls-utils \
            freetype-devel libass-devel \
            libxcb-devel libXfixes-devel \
            libunistring-devel gnutls-devel libtheora-devel libvorbis-devel \
            openjpeg2-devel libvdpau-devel libva-devel libdrm-devel
        ;;

    pacman)
        echo "Installing dependencies for Arch Linux..."
        install_packages \
            wget unzip bzip2 autoconf automake libtool patch make cmake git \
            base-devel pkg-config python numactl bash-completion gnutls \
            freetype2 libass \
            libxcb libxfixes \
            libunistring gnutls libtheora libvorbis \
            openjpeg2 libvdpau libva libdrm
        ;;

    zypper)
        echo "Installing dependencies for openSUSE/SLES..."
        install_packages \
            wget unzip bzip2 autoconf automake libtool patch make cmake git \
            gcc gcc-c++ patterns-devel-base-devel_basis pkg-config python3 \
            libnuma-devel bash-completion gnutls \
            freetype2-devel libass-devel \
            libxcb-devel libXfixes-devel \
            libunistring-devel gnutls-devel libtheora-devel libvorbis-devel \
            openjpeg2-devel libvdpau-devel libva-devel libdrm-devel
        ;;

    *)
        echo "Error: Unsupported distribution. Please install dependencies manually:"
        echo "  - Build tools: gcc, g++, make, cmake, autoconf, automake, libtool"
        echo "  - Development libraries: freetype, libass, libxcb, gnutls, theora, vorbis"
        echo "  - Additional: openjpeg, libvdpau, libva, libdrm, libnuma"
        exit 1
        ;;
esac

echo "============================================================="
echo "  Dependencies installed successfully"
echo "============================================================="
