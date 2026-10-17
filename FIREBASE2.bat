@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\firebase_apps.ps1"
echo.
timeout /t 15
