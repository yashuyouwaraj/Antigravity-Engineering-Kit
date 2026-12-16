@echo off
setlocal
set "KIT_DIR=%~dp0"
if "%KIT_DIR:~-1%"=="\" set "KIT_DIR=%KIT_DIR:~0,-1%"

set "INSTALL_GUI=%KIT_DIR%\scripts\Start-KitInstallerGui.ps1"
if not exist "%INSTALL_GUI%" (
    echo [ERROR] Missing visual installer script: "%INSTALL_GUI%"
    echo Verify that scripts\Start-KitInstallerGui.ps1 is present in "%KIT_DIR%".
    pause
    exit /b 1
)

where powershell.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Windows PowerShell 5.1 (powershell.exe^) was not found on PATH.
    pause
    exit /b 1
)

powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%INSTALL_GUI%" %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo [ERROR] Installer exited with code %RC%.
    pause
)
exit /b %RC%
