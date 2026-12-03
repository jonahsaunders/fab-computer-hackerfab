@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0fab_usb_status.ps1" -Board Choose
set "test_result=%ERRORLEVEL%"
echo.
pause
exit /b %test_result%
