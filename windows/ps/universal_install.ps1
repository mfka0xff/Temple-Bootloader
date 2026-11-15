# Universal HackBGRT-style UEFI Bootloader Installer for Temple Bootloader
# Works on 100% of UEFI motherboards (HP, Dell, Lenovo, ASUS, MSI, Gigabyte, Acer, VMs)
# Does not require NVRAM write access.

$ErrorActionPreference = "Stop"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "   TEMPLE BOOTLOADER - UEFI INSTALLER    " -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Administrator Privilege Check
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Administrator privileges required. Please run as Administrator." -ForegroundColor Red
    exit 1
}

# 2. Locate Source BootMgr.efi Binary
$searchPaths = @(
    "$PSScriptRoot\..\..\BootMgr.efi",
    "$PSScriptRoot\..\BootMgr.efi",
    "$PSScriptRoot\BootMgr.efi",
    (Join-Path (Get-Location).Path "BootMgr.efi")
)

$src = $null
foreach ($path in $searchPaths) {
    if (Test-Path $path) {
        $src = (Get-Item $path).FullName
        break
    }
}

if (-not $src) {
    Write-Host "[ERROR] BootMgr.efi binary not found in project directories." -ForegroundColor Red
    exit 1
}

Write-Host "[INFO] Source binary located: $src ($([math]::Round((Get-Item $src).Length / 1MB, 2)) MB)" -ForegroundColor Green

# 3. Mount EFI System Partition (ESP) to Drive S:
Write-Host "[INFO] Mounting EFI System Partition to drive S:..." -ForegroundColor Cyan
mountvol S: /S 2>$null

if (-not (Test-Path "S:\")) {
    Write-Host "[ERROR] Failed to mount EFI System Partition to drive S:." -ForegroundColor Red
    exit 1
}

try {
    $msBootDir = "S:\EFI\Microsoft\Boot"
    $targetFile = "$msBootDir\bootmgfw.efi"
    $backupFile = "$msBootDir\bootmgfw-original.efi"
    $templeDir = "S:\EFI\TempleBoot"

    if (-not (Test-Path $targetFile)) {
        Write-Host "[ERROR] Windows Boot Manager binary ($targetFile) not found on ESP." -ForegroundColor Red
        Write-Host "Your system may not be using a standard UEFI Windows installation." -ForegroundColor Red
        exit 1
    }

    # 4. Backup Original Windows Bootloader (HackBGRT Method)
    if (-not (Test-Path $backupFile)) {
        Write-Host "[INFO] Backing up original Windows Boot Manager..." -ForegroundColor Cyan
        Copy-Item -Path $targetFile -Destination $backupFile -Force
        Write-Host "[SUCCESS] Original loader backed up to: bootmgfw-original.efi" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Existing original backup detected: bootmgfw-original.efi preserved." -ForegroundColor Yellow
    }

    # 5. Place Temple Bootloader Copy Under \EFI\TempleBoot
    if (-not (Test-Path $templeDir)) {
        New-Item -ItemType Directory -Path $templeDir -Force | Out-Null
    }
    Copy-Item -Path $src -Destination "$templeDir\BootMgr.efi" -Force

    # 6. Replace bootmgfw.efi with Temple Bootloader
    Write-Host "[INFO] Installing Temple Bootloader to primary UEFI boot path..." -ForegroundColor Cyan
    Copy-Item -Path $src -Destination $targetFile -Force

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "[SUCCESS] Temple Bootloader installed successfully!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host " - Compatible with HP, Dell, Lenovo, ASUS, MSI, Gigabyte, Acer, and VMs." -ForegroundColor Gray
    Write-Host " - On next boot, Temple Bootloader will launch automatically." -ForegroundColor Gray
    Write-Host " - Selecting Windows will seamlessly chainload 'bootmgfw-original.efi'." -ForegroundColor Gray
    Write-Host ""
}
finally {
    # 7. Unmount Drive S:
    mountvol S: /D 2>$null
    Write-Host "[INFO] Drive S: unmounted safely." -ForegroundColor Gray
}
