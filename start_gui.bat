@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo Starting AutoProcess Web GUI...
"D:\SoftwareInstallation\Python3147\python.exe" src/web/server.py %*
if errorlevel 1 (
    echo.
    echo [ERROR] Failed to start AutoProcess Web GUI.
    pause
)
