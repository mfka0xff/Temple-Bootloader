#!/bin/bash
# ==============================================================================
# Temple Bootloader - Embedded Assets Generator for Linux
# In Memory of Terry A. Davis (Creator of TempleOS)
# ==============================================================================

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

echo -e "${CYAN}============================================================${NC}"
echo -e "${BOLD}${YELLOW}   TEMPLE BOOTLOADER - GRAPHICAL ASSETS GENERATOR (LINUX)   ${NC}"
echo -e "${CYAN}============================================================${NC}"
echo ""

# Check for python3
if ! command -v python3 &>/dev/null; then
    echo -e "${RED}[ERROR] python3 is required but was not found in PATH.${NC}"
    echo -e "Please install Python 3 (e.g. sudo apt install python3 python3-pip python3-pil)"
    exit 1
fi

echo -e "${CYAN}[1/2] Generating full-screen Terry A. Davis wallpaper assets...${NC}"
python3 "$SCRIPT_DIR/gen_wallpaper.py"

echo ""
echo -e "${CYAN}[2/2] Generating transparent TempleOS logo assets...${NC}"
python3 "$SCRIPT_DIR/gen_logo.py"

echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${BOLD}${GREEN}[SUCCESS] All graphical assets generated successfully!${NC}"
echo -e "${GREEN}============================================================${NC}"
echo -e " - Wallpaper: wallpaper.bin, wallpaper.obj, wallpaper.nasm"
echo -e " - Logo:      logo.bin, logo.obj, logo.nasm"
echo -e "Ready for UEFI binary compilation."
echo ""
