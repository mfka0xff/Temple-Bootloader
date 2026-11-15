Add-Type -AssemblyName System.Drawing

$scriptDir = $PSScriptRoot
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }

$possibleImgPaths = @(
    (Join-Path $scriptDir "..\..\picture\templebootloader.jpg"),
    (Join-Path $scriptDir "..\picture\templebootloader.jpg"),
    (Join-Path $scriptDir "picture\templebootloader.jpg"),
    (Join-Path $scriptDir "templebootloader.jpg"),
    (Join-Path $scriptDir "..\..\picture\templebootloader.png"),
    (Join-Path $scriptDir "..\picture\templebootloader.png"),
    (Join-Path $scriptDir "picture\templebootloader.png")
)

$imgPath = $null
foreach ($p in $possibleImgPaths) {
    if (Test-Path $p) {
        $imgPath = (Get-Item $p).FullName
        break
    }
}

$srcDir = Join-Path $scriptDir "..\..\src"
if (-not (Test-Path $srcDir)) { $srcDir = Join-Path $scriptDir "..\src" }
if (-not (Test-Path $srcDir)) { $srcDir = $scriptDir }

$binPath = Join-Path $srcDir "logo.bin"
$objPath = Join-Path $srcDir "logo.obj"

if (-not $imgPath) {
    Write-Host "[ERROR] Temple Bootloader logo image (templebootloader.jpg) not found in picture directory." -ForegroundColor Red
    exit 1
}

$img = [System.Drawing.Bitmap]::FromFile($imgPath)

$w = 640
$h = 482
Write-Host "Logo target dimensions: ${w}x${h} (source: $($img.Width)x$($img.Height))"

$bmp = New-Object System.Drawing.Bitmap($w, $h)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($img, 0, 0, $w, $h)
$g.Dispose()
$img.Dispose()

$bytes = New-Object byte[] ($w * $h * 4)
$rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
$bmpData = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
[System.Runtime.InteropServices.Marshal]::Copy($bmpData.Scan0, $bytes, 0, $bytes.Length)
$bmp.UnlockBits($bmpData)
$bmp.Dispose()

for ($i = 0; $i -lt $bytes.Length; $i += 4) {
    $b = [int]$bytes[$i + 0]
    $g = [int]$bytes[$i + 1]
    $r = [int]$bytes[$i + 2]

    $diffG = $g - $r
    $diffB = $b - $r
    $cyanDiff = [Math]::Min($diffG, $diffB)

    if ($cyanDiff -gt 90 -and $g -gt 150) {
        $bytes[$i + 3] = [byte]0
    } elseif ($cyanDiff -gt 50 -and $g -gt 140) {
        $alphaRatio = (90.0 - $cyanDiff) / 40.0
        if ($alphaRatio -lt 0) { $alphaRatio = 0 }
        if ($alphaRatio -gt 1) { $alphaRatio = 1 }
        $bytes[$i + 3] = [byte]([int]($alphaRatio * 255))
    } else {
        $bytes[$i + 3] = [byte]255
    }
}

[System.IO.File]::WriteAllBytes($binPath, $bytes)
Write-Host "logo.bin written: $($bytes.Length) bytes ($([math]::Round($bytes.Length / 1MB, 2)) MB)"

function New-CoffObjectFile {
    param(
        [string]$BinaryPath,
        [string]$SymbolName,
        [string]$OutputPath
    )

    $rawBytes = [System.IO.File]::ReadAllBytes($BinaryPath)
    $dataLen = $rawBytes.Length

    $hdrSize = 60
    $dataOffset = $hdrSize
    $symOffset = $hdrSize + $dataLen

    $pad = (4 - ($dataLen % 4)) % 4
    $symOffset += $pad

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)

    $bw.Write([uint16]0x8664)
    $bw.Write([uint16]1)
    $bw.Write([uint32]0)
    $bw.Write([uint32]$symOffset)
    $bw.Write([uint32]1)
    $bw.Write([uint16]0)
    $bw.Write([uint16]0)

    $secName = [System.Text.Encoding]::ASCII.GetBytes(".rdata`0`0")
    $bw.Write($secName, 0, 8)
    $bw.Write([uint32]0)
    $bw.Write([uint32]0)
    $bw.Write([uint32]$dataLen)
    $bw.Write([uint32]$dataOffset)
    $bw.Write([uint32]0)
    $bw.Write([uint32]0)
    $bw.Write([uint16]0)
    $bw.Write([uint16]0)
    $bw.Write([uint32]0x40500040)

    $bw.Write($rawBytes, 0, $dataLen)
    for ($i = 0; $i -lt $pad; $i++) { $bw.Write([byte]0) }

    $symBytes = [System.Text.Encoding]::ASCII.GetBytes($SymbolName)
    if ($symBytes.Length -le 8) {
        $bw.Write($symBytes, 0, $symBytes.Length)
        for ($i = $symBytes.Length; $i -lt 8; $i++) { $bw.Write([byte]0) }
    } else {
        $bw.Write([uint32]0)
        $bw.Write([uint32]4)
    }

    $bw.Write([uint32]0)
    $bw.Write([int16]1)
    $bw.Write([uint16]0)
    $bw.Write([byte]2)
    $bw.Write([byte]0)

    if ($symBytes.Length -gt 8) {
        $strTableLen = 4 + $symBytes.Length + 1
        $bw.Write([uint32]$strTableLen)
        $bw.Write($symBytes, 0, $symBytes.Length)
        $bw.Write([byte]0)
    } else {
        $bw.Write([uint32]4)
    }

    [System.IO.File]::WriteAllBytes($OutputPath, $ms.ToArray())
    $bw.Close()
    $ms.Close()
    Write-Host "COFF Object generated: $OutputPath ($([math]::Round((Get-Item $OutputPath).Length / 1MB, 2)) MB)"

    if (Test-Path $BinaryPath) {
        Remove-Item -Path $BinaryPath -Force -ErrorAction SilentlyContinue
    }
}

New-CoffObjectFile -BinaryPath $binPath -SymbolName "g_LogoData" -OutputPath $objPath
