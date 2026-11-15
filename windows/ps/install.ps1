
$ErrorActionPreference = "Stop"

Write-Host "   TEMPLE BOOTLOADER - UEFI INSTALLER    " -ForegroundColor Yellow
Write-Host ""

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Administrator privileges required. Please run as Administrator." -ForegroundColor Red
    exit 1
}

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

    if (-not (Test-Path $backupFile)) {
        Write-Host "[INFO] Backing up original Windows Boot Manager..." -ForegroundColor Cyan
        Copy-Item -Path $targetFile -Destination $backupFile -Force
        Write-Host "[SUCCESS] Original loader backed up to: bootmgfw-original.efi" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Existing original backup detected: bootmgfw-original.efi preserved." -ForegroundColor Yellow
    }

    if (-not (Test-Path $templeDir)) {
        New-Item -ItemType Directory -Path $templeDir -Force | Out-Null
    }
    Copy-Item -Path $src -Destination "$templeDir\BootMgr.efi" -Force

    Write-Host "[INFO] Installing Temple Bootloader to primary UEFI boot path..." -ForegroundColor Cyan
    Copy-Item -Path $src -Destination $targetFile -Force

    Write-Host ""
    Write-Host "[SUCCESS] Temple Bootloader installed successfully!" -ForegroundColor Green
    Write-Host " - Compatible with HP, Dell, Lenovo, ASUS, MSI, Gigabyte, Acer, and VMs." -ForegroundColor Gray
    Write-Host " - On next boot, Temple Bootloader will launch automatically." -ForegroundColor Gray
    Write-Host " - Selecting Windows will seamlessly chainload 'bootmgfw-original.efi'." -ForegroundColor Gray
    Write-Host ""
}
finally {
    mountvol S: /D 2>$null
    Write-Host "[INFO] Drive S: unmounted safely." -ForegroundColor Gray
}
