# Temple Bootloader - A Tribute to Terry A. Davis (Creator of TempleOS)

A lightweight, high-performance stand-alone x86-64 UEFI Boot Manager distributed as a PE32+ `.efi` executable. Features dynamic resolution scaling, custom full-screen wallpaper of Terry A. Davis, transparent TempleOS tribute logo rendering, retro 16-color VGA aesthetic, event-driven countdown, and direct Windows/Linux bootchain integration.

Inspired by the design philosophy of `systemd-boot, rEFInd and TempleOS`.

---

## 1. Things.

- **Multi-OS Discovery Engine (rEFInd-Style)**:
  - Scans all storage devices and partitions across NVMe, SATA, and USB media via `EFI_SIMPLE_FILE_SYSTEM_PROTOCOL`.
  - Automatically identifies installed OS loaders: Windows, Ubuntu, Arch Linux, Linux Mint, Fedora, Debian, Pop!_OS, openSUSE, systemd-boot, and GRUB.
  - Dynamically renders uniform button cards for all detected operating systems.
  - Symmetrically places "Firmware Settings" at the bottom of the list.

- **Dual Build Support**:
  - **Native Windows MSVC Build**: Compiles freestanding UEFI binaries using MSVC `cl.exe` and `link.exe` (no EDK2 installation required).
  - **Linux EDK2 Build**: Tianocore EDK2 standard build via GCC and NASM.

---

## 2. Project Structure

```
.
├── windows/                   # Windows automation and build scripts
│   ├── bat/                      # Windows batch automation scripts
│   │   ├── Universal_Install.bat    # Universal 1-Click installer
│   │   ├── Universal_Uninstall.bat  # Universal 1-Click uninstaller
│   │   └── build_efi.bat            # Native Windows MSVC 1-click build script
│   └── ps/                       # PowerShell helper and asset conversion scripts
│       ├── universal_install.ps1    # Universal 1-Click installer for Windows
│       ├── universal_clean.ps1      # Universal 1-Click uninstaller for Windows
│       ├── gen_logo.ps1             # Asset converter: Logo -> COFF object
│       └── gen_wallpaper_1080.ps1   # Asset converter: Wallpaper -> COFF object
│
├── linux/                     # Linux automation and build scripts
│   ├── build.sh                  # 1-Click build script (EDK2 & freestanding MinGW)
│   ├── universal_install.sh      # Universal 1-Click installer (HackBGRT & NVRAM)
│   ├── universal_uninstall.sh    # Universal 1-Click uninstaller (stock boot restore)
│   ├── gen_assets.sh             # Graphical assets generator wrapper
│   ├── gen_wallpaper.py          # Wallpaper -> BGRA + COFF + NASM converter
│   ├── gen_logo.py               # Logo -> BGRA + COFF + NASM converter (chroma-key)

│
├── picture/                   # Graphical assets
│   ├── terry.jpg                 # Full-screen background wallpaper (Terry A. Davis)
│   └── templebootloader.jpg      # Transparent Temple Bootloader logo overlay asset
│
├── src/                       # Source code and build definitions
│   ├── BootMgr.c                 # Application entry point & main UI event loop
│   ├── BootMgr.h                 # Boot options and configuration definitions
│   ├── BootMgr.inf               # EDK2 module definition
│   ├── BootMgr.dsc               # EDK2 platform description
│   ├── Graphics.c                # GOP blitting, scaling engine, alpha blending & fonts
│   ├── Graphics.h                # Graphics subsystem interface
│   ├── Input.c                   # Non-blocking keyboard input handler
│   ├── Input.h                   # Input interface declarations
│   ├── Timer.c                   # UEFI event timer management
│   ├── Timer.h                   # Timer interface declarations
│   ├── OsBoot.c                  # Multi-OS detection & chainloading engine
│   ├── OsBoot.h                  # OS bootloader structures and signatures
│   ├── FirmwareSetup.c           # UEFI OsIndications variable management & reboot
│   ├── FirmwareSetup.h           # Firmware setup interface
│   ├── Helpers.h                 # Hardware intrinsic prototypes
│   ├── Helpers.nasm              # x86-64 NASM low-level routines (EDK2 build)
│   ├── msvc_support.c            # Freestanding runtime support & intrinsics for MSVC
│   ├── msvc_include/             # Freestanding UEFI standard headers for MSVC
│
├── BootMgr.efi                # Precompiled x64 PE32+ UEFI executable (~5.68 MB)
├── LICENSE                    # MIT License
├── .gitignore                 # Git ignore rules
└── README.md                  # Project documentation
```

---

## 3. Building

### Option A: Windows (MSVC - Recommended)

Requires **Visual Studio 2022** or **Visual Studio 2026** (Community / Professional / Build Tools) with Desktop Development with C++. No EDK2 setup is required.

Run the build script inside `windows/bat/`:
```cmd
windows\bat\build_efi.bat
```

The script will:
1. Initialize the x64 developer environment via `vcvars64.bat`.
2. Automatically convert images in `picture/` into linkable COFF object files (`wallpaper.obj`, `logo.obj`) inside `src/`.
3. Compile all C source files inside `src/` with freestanding flags (`/GS-`, `/O2`, `/TC`).
4. Link `BootMgr.efi` at the project root via `link.exe /subsystem:efi_application`.
5. Clean up temporary build artifacts automatically.

### Option B: Linux (Standalone MinGW-w64 - Recommended)

Requires `gcc-mingw-w64` and `python3-pil` (or `pillow`). No EDK2 setup is required:
```bash
./linux/build.sh --standalone
```

### Option C: Linux (Tianocore EDK2)

Requires `gcc`, `nasm`, `python3`, and an EDK2 workspace:
```bash
export EDK2_PATH=/path/to/edk2
./linux/build.sh --edk2
```

---

## 4. Installation & Uninstallation

### Windows
- **Install**: Right-click `windows\bat\Universal_Install.bat` and select **Run as Administrator** (or double-click to elevate automatically).
- **Uninstall**: Right-click `windows\bat\Universal_Uninstall.bat` and select **Run as Administrator** to restore the stock Windows Boot Manager.

### Linux
- **Install**: Run `sudo ./linux/universal_install.sh` (installs to `/EFI/TempleBoot/BootMgr.efi`, configures HackBGRT chainloading, and registers UEFI NVRAM boot entry).
- **Uninstall**: Run `sudo ./linux/universal_uninstall.sh` (restores original `bootmgfw.efi`, removes TempleBoot, and clears NVRAM entries).

---

This project is licensed under the [MIT License](LICENSE).
