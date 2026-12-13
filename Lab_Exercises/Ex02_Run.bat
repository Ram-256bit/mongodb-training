@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Scripts\Run_Exercise.ps1" -ExerciseScript "%~dp0Ex02_Two_Phase_Commit.js"
set "result=%errorlevel%"
if not "%result%"=="0" echo Exercise 02 failed. See the error above.
pause
exit /b %result%
