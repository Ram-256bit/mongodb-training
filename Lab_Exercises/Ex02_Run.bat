@echo off
setlocal
if exist "%ProgramFiles%\mongosh\mongosh.exe" set "PATH=%ProgramFiles%\mongosh;%PATH%"
where mongosh.exe >nul 2>&1
if errorlevel 1 (
    echo MongoDB Shell was not found. Run Installation\Install_MongoDB.ps1 first.
    pause
    exit /b 1
)
mongosh.exe "mongodb://127.0.0.1:27017/?serverSelectionTimeoutMS=5000" --norc --quiet --file "%~dp0Ex02_Two_Phase_Commit.js"
set "result=%errorlevel%"
if not "%result%"=="0" echo Exercise 02 failed. See the error above.
pause
exit /b %result%
