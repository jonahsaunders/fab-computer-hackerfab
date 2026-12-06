@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0read_serial.ps1"
set "result=%ERRORLEVEL%"
echo.
pause
exit /b %result%
