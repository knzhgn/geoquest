@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\setup.ps1"
echo.
timeout /t 10
