@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0check_card_links.ps1" -Guided
set "result=%ERRORLEVEL%"
echo.
pause
exit /b %result%
