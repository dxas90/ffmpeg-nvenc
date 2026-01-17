#!/bin/bash
set -e

# Get the directory where this script is located
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

source "$CURRENT_DIR/vars.sh"

echo "============================================================="
echo "  Installing NVIDIA CUDA Toolkit and Drivers"
echo "============================================================="

# Detect distribution
detect_distro

# Check if CUDA is already installed
if command -v nvcc &> /dev/null; then
    echo "CUDA toolkit is already installed:"
    nvcc --version
    echo ""
    read -p "Skip CUDA installation? (Y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        echo "Skipping CUDA installation."
        echo "============================================================="
        echo "  NVIDIA CUDA already installed - skipped"
        echo "============================================================="
        exit 0
    fi
fi

# Check if NVIDIA GPU is present
if ! lspci | grep -i nvidia > /dev/null 2>&1; then
    echo "Warning: No NVIDIA GPU detected. CUDA functionality may not work."
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

case $PKG_MANAGER in
    apt)
        echo "Installing NVIDIA packages for Debian/Ubuntu..."

        # Add non-free repository for Debian
        if [ "$DISTRO" = "debian" ]; then
            if [ ! -f /etc/apt/sources.list.d/non-free.list ]; then
                echo "deb http://deb.debian.org/debian/ $(lsb_release -cs) non-free non-free-firmware contrib" | sudo tee /etc/apt/sources.list.d/non-free.list
            fi
        fi

        sudo apt-get update

        # Install NVIDIA driver
        sudo DEBIAN_FRONTEND=noninteractive apt-get -y install nvidia-driver || \
            sudo DEBIAN_FRONTEND=noninteractive apt-get -y install nvidia-driver-525 || \
            sudo DEBIAN_FRONTEND=noninteractive apt-get -y install nvidia-driver-515

        # Workaround for man page directory issue
        sudo mkdir -p /usr/share/man/man1

        # Install CUDA toolkit
        sudo DEBIAN_FRONTEND=noninteractive apt-get -y install nvidia-cuda-toolkit

        sudo apt-get autoremove -y && sudo apt-get autoclean
        ;;

    dnf|yum)
        echo "Installing NVIDIA packages for RHEL/Fedora/CentOS..."

        # Install kernel development packages (skip if already installed)
        echo "Installing kernel development packages..."
        sudo $PKG_MANAGER -y install kernel-devel kernel-headers || \
            sudo $PKG_MANAGER -y install kernel-devel || true

        # Install development tools group
        echo "Installing development tools..."
        sudo $PKG_MANAGER -y group install "Development Tools" || \
            sudo $PKG_MANAGER -y groupinstall "Development Tools" || \
            sudo $PKG_MANAGER -y install gcc gcc-c++ make || true

        # For Fedora, use official repos; for RHEL/CentOS, try to add CUDA repo
        if [ "$DISTRO" = "fedora" ]; then
            echo "Detected Fedora, using system repositories..."

            # Check if RPM Fusion is available
            if ! sudo $PKG_MANAGER repolist | grep -q rpmfusion; then
                echo "Installing RPM Fusion repositories..."
                sudo $PKG_MANAGER -y install https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm || true
                sudo $PKG_MANAGER -y install https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm || true
            fi

            # Install NVIDIA drivers from RPM Fusion
            echo "Installing NVIDIA drivers from RPM Fusion..."
            sudo $PKG_MANAGER -y install akmod-nvidia || \
                sudo $PKG_MANAGER -y install kmod-nvidia || true

            # Install CUDA libraries (runtime only, not full toolkit)
            echo "Installing CUDA runtime libraries..."
            sudo $PKG_MANAGER -y install xorg-x11-drv-nvidia-cuda xorg-x11-drv-nvidia-cuda-libs || true

            # CRITICAL: We need CUDA headers to BUILD FFmpeg, not just runtime libraries
            echo ""
            echo "============================================================="
            echo "  IMPORTANT: CUDA Headers Required"
            echo "============================================================="
            echo "To compile FFmpeg with NVENC support, we need CUDA headers."
            echo "Fedora's RPM Fusion only provides runtime libraries, not headers."
            echo ""
            echo "Options:"
            echo "  1) Install CUDA toolkit from NVIDIA (includes headers + compiler)"
            echo "  2) Install only CUDA headers (minimal, for compilation only)"
            echo ""
            read -p "Install CUDA toolkit/headers? (Y/n) " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Nn]$ ]]; then
                echo "Adding NVIDIA CUDA repository..."
                FEDORA_VERSION=$(rpm -E %fedora)

                # Check if current Fedora version is supported
                SUPPORTED_FEDORA="42"  # Latest supported version
                if [ "$FEDORA_VERSION" -gt "$SUPPORTED_FEDORA" ]; then
                    echo "Warning: Fedora $FEDORA_VERSION not yet supported by NVIDIA."
                    echo "Attempting to use Fedora $SUPPORTED_FEDORA repository (should work)..."
                    FEDORA_VERSION=$SUPPORTED_FEDORA
                fi

                # Add NVIDIA repository
                REPO_URL="https://developer.download.nvidia.com/compute/cuda/repos/fedora${FEDORA_VERSION}/x86_64/cuda-fedora${FEDORA_VERSION}.repo"
                echo "Using repository: $REPO_URL"

                sudo dnf config-manager addrepo --from-repofile="$REPO_URL" 2>/dev/null || \
                    sudo dnf config-manager --add-repo "$REPO_URL" 2>/dev/null || {
                    echo "Warning: Could not add NVIDIA repo automatically."
                    echo "You can manually install CUDA from: https://developer.nvidia.com/cuda-downloads"
                }

                echo "Installing CUDA development packages..."
                # Try different package combinations
                if sudo $PKG_MANAGER -y install cuda-toolkit-12-6; then
                    echo "✓ CUDA toolkit 12.6 installed"
                elif sudo $PKG_MANAGER -y install cuda-toolkit; then
                    echo "✓ CUDA toolkit installed"
                elif sudo $PKG_MANAGER -y install cuda-cudart-devel cuda-driver-devel cuda-nvcc; then
                    echo "✓ CUDA development packages installed"
                elif sudo $PKG_MANAGER -y install cuda; then
                    echo "✓ CUDA meta-package installed"
                else
                    echo "⚠ Warning: Could not install CUDA development packages from repository."
                    echo ""
                    echo "Attempting to install minimal CUDA headers manually..."

                    # Download and extract just the headers
                    CUDA_HEADERS_URL="https://developer.download.nvidia.com/compute/cuda/12.6.3/local_installers/cuda_12.6.3_560.35.05_linux.run"
                    TEMP_DIR=$(mktemp -d)

                    echo "Downloading CUDA installer (this may take a few minutes)..."
                    if wget -q --show-progress -O "$TEMP_DIR/cuda_installer.run" "$CUDA_HEADERS_URL"; then
                        chmod +x "$TEMP_DIR/cuda_installer.run"
                        echo "Extracting CUDA headers..."
                        sudo "$TEMP_DIR/cuda_installer.run" --silent --toolkit --toolkitpath=/usr/local/cuda --no-man-page --no-opengl-libs --no-drm || {
                            echo "⚠ Full installation failed, trying header-only extraction..."
                            "$TEMP_DIR/cuda_installer.run" --extract="$TEMP_DIR/cuda_extracted"
                            if [ -d "$TEMP_DIR/cuda_extracted" ]; then
                                sudo mkdir -p /usr/local/cuda/include
                                sudo cp -r "$TEMP_DIR/cuda_extracted"*/targets/x86_64-linux/include/* /usr/local/cuda/include/ 2>/dev/null || true
                            fi
                        }
                        rm -rf "$TEMP_DIR"
                        echo "✓ CUDA headers extracted to /usr/local/cuda"
                    else
                        echo "✗ Failed to download CUDA installer"
                        echo ""
                        echo "MANUAL INSTALLATION REQUIRED:"
                        echo "Visit: https://developer.nvidia.com/cuda-downloads"
                        echo "Download and install CUDA toolkit manually"
                        rm -rf "$TEMP_DIR"
                    fi
                fi
            else
                echo ""
                echo "⚠ WARNING: Skipping CUDA headers installation."
                echo "FFmpeg compilation will FAIL without CUDA headers!"
                echo ""
                echo "You must install CUDA headers before building FFmpeg."
                echo "Run this script again and choose 'Y' to install headers."
            fi
        else
            # For RHEL/CentOS, use NVIDIA's repo
            echo "Detected RHEL/CentOS, attempting to add NVIDIA repository..."

            if [ ! -f /etc/yum.repos.d/cuda.repo ]; then
                # Try to determine correct repo URL
                if [ "$PKG_MANAGER" = "dnf" ]; then
                    sudo dnf config-manager --add-repo=https://developer.download.nvidia.com/compute/cuda/repos/rhel${DISTRO_VERSION:-8}/x86_64/cuda-rhel${DISTRO_VERSION:-8}.repo || true
                else
                    sudo yum-config-manager --add-repo https://developer.download.nvidia.com/compute/cuda/repos/rhel${DISTRO_VERSION:-8}/x86_64/cuda-rhel${DISTRO_VERSION:-8}.repo || true
                fi
            fi

            # Install CUDA toolkit
            sudo $PKG_MANAGER -y install cuda-toolkit || \
                sudo $PKG_MANAGER -y install cuda || true
        fi

        # Set up environment if CUDA is installed
        if [ -d /usr/local/cuda ] || [ -d /usr/lib64/cuda ]; then
            if [ ! -f /etc/profile.d/cuda.sh ]; then
                echo 'export PATH=/usr/local/cuda/bin:$PATH' | sudo tee /etc/profile.d/cuda.sh
                echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH' | sudo tee -a /etc/profile.d/cuda.sh
            fi
        fi
        ;;

    pacman)
        echo "Installing NVIDIA packages for Arch Linux..."

        # Install NVIDIA drivers and CUDA
        sudo pacman -Sy --noconfirm nvidia nvidia-utils cuda
        ;;

    zypper)
        echo "Installing NVIDIA packages for openSUSE/SLES..."

        # Add NVIDIA repository
        sudo zypper addrepo --refresh https://developer.download.nvidia.com/compute/cuda/repos/opensuse15/x86_64/cuda-opensuse15.repo || true

        # Install CUDA toolkit
        sudo zypper -n install cuda
        ;;

    *)
        echo "Error: Automatic NVIDIA CUDA installation not supported for this distribution."
        echo "Please install NVIDIA CUDA toolkit manually from:"
        echo "  https://developer.nvidia.com/cuda-downloads"
        echo ""
        echo "After installation, ensure CUDA is in your PATH:"
        echo "  export PATH=/usr/local/cuda/bin:\$PATH"
        echo "  export LD_LIBRARY_PATH=/usr/local/cuda/lib64:\$LD_LIBRARY_PATH"
        exit 1
        ;;
esac

# Verify CUDA installation
echo ""
echo "============================================================="
echo "  Verifying CUDA Installation"
echo "============================================================="

# Check for CUDA headers (REQUIRED for building FFmpeg)
CUDA_HEADERS_FOUND=false
CUDA_HEADER_PATHS=(
    "/usr/local/cuda/include/cuda.h"
    "/usr/include/cuda.h"
    "/opt/cuda/include/cuda.h"
)

echo "Checking for CUDA headers (required for compilation)..."
for header_path in "${CUDA_HEADER_PATHS[@]}"; do
    if [ -f "$header_path" ]; then
        echo "✓ CUDA headers found: $header_path"
        CUDA_HEADERS_FOUND=true
        break
    fi
done

if ! $CUDA_HEADERS_FOUND; then
    echo "✗ CUDA headers NOT found!"
    echo ""
    echo "ERROR: CUDA headers are required to compile FFmpeg with NVENC support."
    echo "Please install CUDA development package or run this script again."
    echo ""
fi

# Check for CUDA in various possible locations
CUDA_FOUND=false
CUDA_LOCATIONS=(
    "$CUDA_DIR"
    "/usr/local/cuda"
    "/usr/lib64/cuda"
    "/opt/cuda"
)

for location in "${CUDA_LOCATIONS[@]}"; do
    if [ -d "$location" ]; then
        echo "✓ CUDA directory found at: $location"
        if [ -x "$location/bin/nvcc" ]; then
            echo "✓ NVCC compiler found:"
            "$location/bin/nvcc" --version || true
            CUDA_FOUND=true
            break
        fi
        CUDA_FOUND=true
    fi
done

# Check for CUDA libraries (sufficient for FFmpeg even without full toolkit)
if [ -f /usr/lib64/libcuda.so ] || [ -f /usr/lib64/libcuda.so.1 ]; then
    echo "✓ CUDA runtime libraries found in /usr/lib64/"
    CUDA_FOUND=true
fi

if [ -f /usr/lib64/libnvcuvid.so ] || [ -f /usr/lib64/libnvcuvid.so.1 ]; then
    echo "✓ NVIDIA Video Decode library (libnvcuvid) found"
    CUDA_FOUND=true
fi

if ! $CUDA_FOUND; then
    echo "⚠ Warning: CUDA libraries not found at standard locations"
    echo "  You may need to install CUDA manually or update CUDA_DIR in vars.sh"
    echo ""
    echo "  For FFmpeg NVENC support, you need:"
    echo "  - libcuda.so (CUDA runtime)"
    echo "  - libnvcuvid.so (Video decoder)"
    echo "  - NVIDIA headers (installed via nv-codec-header.sh)"
else
    echo ""
    if $CUDA_HEADERS_FOUND; then
        echo "✓ ✓ ✓ CUDA installation complete and verified!"
        echo "✓ Headers found - FFmpeg compilation can proceed"
        echo "✓ Runtime libraries found - FFmpeg NVENC will work"
    else
        echo "⚠ ⚠ ⚠ PARTIAL CUDA installation"
        echo "✓ Runtime libraries found - FFmpeg can RUN with NVENC"
        echo "✗ Headers NOT found - FFmpeg CANNOT BE COMPILED"
        echo ""
        echo "ACTION REQUIRED:"
        echo "You MUST install CUDA headers before building FFmpeg!"
        echo "Options:"
        echo "  1) Run: sudo dnf install cuda-toolkit (from NVIDIA repo)"
        echo "  2) Download from: https://developer.nvidia.com/cuda-downloads"
        echo "  3) Re-run this script and choose 'Y' to install headers"
    fi
fi

echo "============================================================="
echo "  NVIDIA CUDA installation completed"
echo "  Note: You may need to reboot for driver changes to take effect"
echo "============================================================="
