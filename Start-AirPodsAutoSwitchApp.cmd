@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
set "APP_SCRIPT=%SCRIPT_DIR%AirPodsAutoSwitchApp.ps1"
set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

if not exist "%APP_SCRIPT%" (
    echo Could not find "%APP_SCRIPT%".
    pause
    exit /b 1
)

if not exist "%PS_EXE%" (
    echo Could not find Windows PowerShell at "%PS_EXE%".
    pause
    exit /b 1
)

start "" "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -STA -File "%APP_SCRIPT%"
exit /b 0
