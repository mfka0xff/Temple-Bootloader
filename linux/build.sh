#!/bin/bash
# Temple Bootloader - UEFI Application Build Script for Linux
# In Memory of Terry A. Davis (Creator of TempleOS)


set -e

# Terminal colors
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_DIR="$ROOT_DIR/src"


echo -e "${BOLD}${YELLOW} [Temple Bootloader] Building UEFI Bootloader for Linux     ${NC}"
echo -e "${YELLOW} In Memory of Terry A. Davis (Creator of TempleOS)          ${NC}"
echo ""

BUILD_MODE="auto"
BUILD_TARGET="RELEASE"

# Parse command line options
for arg in "$@"; do
    case "$arg" in
        --debug|-d)
            BUILD_TARGET="DEBUG"
            ;;
        --release|-r)
            BUILD_TARGET="RELEASE"
            ;;
        --edk2)
            BUILD_MODE="edk2"
            ;;
        --standalone|--mingw)
            BUILD_MODE="mingw"
            ;;
        --help|-h)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --release, -r     Build release binary (default)"
            echo "  --debug, -d       Build debug binary"
            echo "  --edk2            Force Tianocore EDK2 build"
            echo "  --standalone      Force standalone MinGW-w64 build (no EDK2 needed)"
            echo "  --help, -h        Show this help message"
            exit 0
            ;;
    esac
done

# ------------------------------------------------------------------------------
# 1. Prepare Embedded Graphical Assets
# ------------------------------------------------------------------------------
echo -e "${CYAN}[1/3] Checking embedded graphical assets...${NC}"

NEED_ASSETS=0
if [ ! -f "$SRC_DIR/wallpaper.bin" ] || [ ! -f "$SRC_DIR/wallpaper.obj" ]; then
    NEED_ASSETS=1
fi
if [ ! -f "$SRC_DIR/logo.bin" ] || [ ! -f "$SRC_DIR/logo.obj" ]; then
    NEED_ASSETS=1
fi

if [ "$NEED_ASSETS" -eq 1 ]; then
    echo -e "${YELLOW}[INFO] Graphical assets missing. Generating now...${NC}"
    if command -v python3 &>/dev/null; then
        python3 "$SCRIPT_DIR/gen_wallpaper.py"
        python3 "$SCRIPT_DIR/gen_logo.py"
    else
        echo -e "${RED}[ERROR] python3 is required to generate graphical assets.${NC}"
        echo -e "Please install python3 and python3-pil (or run pip install pillow)."
        exit 1
    fi
else
    echo -e "${GREEN}[OK] Assets wallpaper.obj and logo.obj are present.${NC}"
fi

# ------------------------------------------------------------------------------
# 2. Detect Build Toolchain
# ------------------------------------------------------------------------------
echo ""
echo -e "${CYAN}[2/3] Detecting build toolchain...${NC}"

# Find EDK2 directory candidates if in auto or edk2 mode
EDK2_DIR=""
if [ "$BUILD_MODE" = "auto" ] || [ "$BUILD_MODE" = "edk2" ]; then
    CANDIDATES=(
        "${EDK2_PATH:-}"
        "${WORKSPACE:-}"
        "$HOME/edk2"
        "/usr/src/edk2"
        "/opt/edk2"
    )
    for c in "${CANDIDATES[@]}"; do
        if [ -n "$c" ] && [ -d "$c" ] && [ -f "$c/edksetup.sh" ]; then
            EDK2_DIR="$c"
            break
        fi
    done
fi

SELECTED_METHOD=""
if [ "$BUILD_MODE" = "edk2" ]; then
    if [ -z "$EDK2_DIR" ]; then
        echo -e "${RED}[ERROR] EDK2 workspace not found.${NC}"
        echo -e "Please export EDK2_PATH=/path/to/edk2 or install EDK2."
        exit 1
    fi
    SELECTED_METHOD="edk2"
elif [ "$BUILD_MODE" = "mingw" ]; then
    if ! command -v x86_64-w64-mingw32-gcc &>/dev/null; then
        echo -e "${RED}[ERROR] x86_64-w64-mingw32-gcc not found in PATH.${NC}"
        echo -e "Please install it with: sudo apt install gcc-mingw-w64"
        exit 1
    fi
    SELECTED_METHOD="mingw"
else
    # Auto-detect: prefer EDK2 if available, otherwise MinGW-w64
    if [ -n "$EDK2_DIR" ]; then
        SELECTED_METHOD="edk2"
    elif command -v x86_64-w64-mingw32-gcc &>/dev/null; then
        SELECTED_METHOD="mingw"
    else
        echo -e "${RED}[ERROR] No supported UEFI compiler found.${NC}"
        echo -e ""
        echo -e "You can install either:"
        echo -e " 1) Standalone MinGW-w64 (Recommended, Fast, ~50MB):"
        echo -e "    ${BOLD}sudo apt install gcc-mingw-w64${NC}   (Debian/Ubuntu/Mint)"
        echo -e "    ${BOLD}sudo dnf install mingw64-gcc${NC}     (Fedora)"
        echo -e "    ${BOLD}sudo pacman -S mingw-w64-gcc${NC}    (Arch Linux)"
        echo -e ""
        echo -e " 2) Tianocore EDK2:"
        echo -e "    Clone edk2 and set: export EDK2_PATH=/path/to/edk2"
        exit 1
    fi
fi

# ------------------------------------------------------------------------------
# 3. Compile and Link BootMgr.efi
# ------------------------------------------------------------------------------
echo ""
echo -e "${CYAN}[3/3] Compiling and Linking BootMgr.efi (${SELECTED_METHOD} - ${BUILD_TARGET})...${NC}"

if [ "$SELECTED_METHOD" = "edk2" ]; then
    echo -e "[INFO] Using EDK2 workspace: $EDK2_DIR"
    ln -sfn "$SRC_DIR" "$EDK2_DIR/BootMgrPkg"

    pushd "$EDK2_DIR" > /dev/null
    # shellcheck disable=SC1091
    source edksetup.sh
    build -a X64 -t GCC -p BootMgrPkg/BootMgr.dsc -b "$BUILD_TARGET"
    popd > /dev/null

    BUILT_EFI="$EDK2_DIR/Build/BootMgr/${BUILD_TARGET}_GCC/X64/BootMgr.efi"
    if [ ! -f "$BUILT_EFI" ]; then
        echo -e "${RED}[ERROR] EDK2 build finished but output binary was not found at:${NC} $BUILT_EFI"
        exit 1
    fi
    cp -f "$BUILT_EFI" "$ROOT_DIR/BootMgr.efi"

elif [ "$SELECTED_METHOD" = "mingw" ]; then
    echo -e "[INFO] Using freestanding MinGW-w64 compiler..."
    pushd "$SRC_DIR" > /dev/null

    C_FILES=(
        "BootMgr.c"
        "Graphics.c"
        "Input.c"
        "Timer.c"
        "OsBoot.c"
        "FirmwareSetup.c"
        "msvc_support.c"
    )

    CFLAGS=(
        "-c"
        "-O2"
        "-nostdlib"
        "-mno-red-zone"
        "-fno-stack-protector"
        "-fshort-wchar"
        "-Wall"
        "-Wextra"
        "-Wno-unused-parameter"
        "-Wno-missing-field-initializers"
        "-Imsvc_include"
        "-I."
    )

    OBJ_FILES=()
    for cfile in "${C_FILES[@]}"; do
        obj="${cfile%.c}.o"
        echo "  CC $cfile -> $obj"
        x86_64-w64-mingw32-gcc "${CFLAGS[@]}" "$cfile" -o "$obj"
        OBJ_FILES+=("$obj")
    done

    LDFLAGS=(
        "-nostdlib"
        "-Wl,--subsystem,10"
        "-Wl,-e,UefiMain"
        "-Wl,--image-base,0x140000000"
        "-o" "$ROOT_DIR/BootMgr.efi"
    )

    echo "  LD BootMgr.efi..."
    x86_64-w64-mingw32-gcc "${LDFLAGS[@]}" "${OBJ_FILES[@]}" "wallpaper.obj" "logo.obj"

    # Cleanup temporary compile objects
    rm -f "${OBJ_FILES[@]}"
    popd > /dev/null
fi

# Verify output
if [ -f "$ROOT_DIR/BootMgr.efi" ]; then
    SIZE_BYTES=$(stat -c%s "$ROOT_DIR/BootMgr.efi" 2>/dev/null || stat -f%z "$ROOT_DIR/BootMgr.efi" 2>/dev/null || wc -c < "$ROOT_DIR/BootMgr.efi")
    SIZE_MB=$(awk -v s="$SIZE_BYTES" 'BEGIN { printf "%.2f", s / (1024 * 1024) }')
    echo ""
    echo -e "${GREEN}============================================================${NC}"
    echo -e "${BOLD}${GREEN}[SUCCESS] BootMgr.efi built successfully!${NC}"
    echo -e " Output: ${BOLD}$ROOT_DIR/BootMgr.efi${NC}"
    echo -e " Size:   ${BOLD}${SIZE_BYTES} bytes (${SIZE_MB} MB)${NC}"
    echo -e "${GREEN}============================================================${NC}"
else
    echo -e "${RED}[ERROR] BootMgr.efi could not be created.${NC}"
    exit 1
fi
