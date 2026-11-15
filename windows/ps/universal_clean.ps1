# Universal HackBGRT-style UEFI Bootloader Uninstaller for Temple Bootloader
# Safely restores original Windows Boot Manager

$ErrorActionPreference = "Stop"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "   TEMPLE BOOTLOADER - UNIVERSAL RESTORE / UNINSTALLER       " -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Administrator privileges required. Please run as Administrator." -ForegroundColor Red
    exit 1
}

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

    if (Test-Path $backupFile) {
        Write-Host "[INFO] Restoring original Windows Boot Manager..." -ForegroundColor Cyan
        Copy-Item -Path $backupFile -Destination $targetFile -Force
        Remove-Item -Path $backupFile -Force
        Write-Host "[SUCCESS] Stock bootmgfw.efi restored and backup removed." -ForegroundColor Green
    } else {
        Write-Host "[WARNING] Backup file (bootmgfw-original.efi) not found. bootmgfw.efi left untouched." -ForegroundColor Yellow
    }

    if (Test-Path $templeDir) {
        Remove-Item -Path $templeDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "[INFO] Cleaned \EFI\TempleBoot directory." -ForegroundColor Gray
    }

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "[SUCCESS] Stock Windows boot chain restored successfully!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host ""
}
finally {
    mountvol S: /D 2>$null
    Write-Host "[INFO] Drive S: unmounted safely." -ForegroundColor Gray
}
