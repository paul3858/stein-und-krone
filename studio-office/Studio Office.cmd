@echo off
powershell.exe -NoProfile -File "%~dp0Start-StudioOffice.ps1"
if errorlevel 1 pause
