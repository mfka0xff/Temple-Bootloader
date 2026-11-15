@echo off
setlocal
chcp 65001 >nul
title Temple Bootloader - Universal Uninstaller (Stock Windows Restore)

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [INFO] Requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process cmd.exe -ArgumentList '/k \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"

echo [INFO] Restoring stock Windows bootloader...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\ps\universal_clean.ps1"

echo.
echo Press any key to exit...
pause >nul
