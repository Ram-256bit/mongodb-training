@echo off
setlocal DisableDelayedExpansion
set "POWERSHELL=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "MONGODB_SETUP_LAUNCHER=%~f0"
set "MONGODB_SETUP_SCRIPT=%~dp0Scripts\Install_MongoDB_Community_Server_Shell_And_Compass.ps1"

if not exist "%MONGODB_SETUP_SCRIPT%" (
    echo The PowerShell installer is missing. Keep the Scripts folder next to Install_MongoDB.bat.
    pause
    exit /b 1
)

if /i "%~1"=="--elevated" goto install

"%POWERSHELL%" -NoProfile -Command "$ErrorActionPreference = 'Stop'; Start-Process -FilePath $env:MONGODB_SETUP_LAUNCHER -ArgumentList '--elevated' -Verb RunAs"
if errorlevel 1 (
    echo Setup could not start with administrator privileges.
    pause
    exit /b 1
)
exit /b 0

:install
"%POWERSHELL%" -NoProfile -ExecutionPolicy Bypass -File "%MONGODB_SETUP_SCRIPT%"
set "result=%errorlevel%"
if not "%result%"=="0" echo Setup failed. See the message above.
pause
exit /b %result%
