@echo off
setlocal
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File "%~dp0board_test_gui.ps1"
if errorlevel 1 pause
