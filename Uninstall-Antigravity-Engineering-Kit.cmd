@echo off
setlocal
set "PROJECT_DIR=%~dp0"
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"

set "UNINSTALL_GUI=%PROJECT_DIR%\scripts\Start-KitUninstallerGui.ps1"
if not exist "%UNINSTALL_GUI%" (
    echo [ERROR] Missing visual uninstaller script: "%UNINSTALL_GUI%"
    echo Verify that scripts\Start-KitUninstallerGui.ps1 is present in "%PROJECT_DIR%".
    pause
    exit /b 1
)

where powershell.exe >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Windows PowerShell 5.1 (powershell.exe^) was not found on PATH.
    pause
    exit /b 1
)

powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%UNINSTALL_GUI%" -InitialTargetPath "%PROJECT_DIR%"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo [ERROR] Uninstaller exited with code %RC%.
    pause
)
exit /b %RC%
