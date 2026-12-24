@echo off
chcp 65001 >nul
title untitled.links
set "self=%~f0"
if not exist "%~dp0install-apps-gui.ps1" (
    echo Рядом нет файла install-apps-gui.ps1. Распакуйте оба файла в одну папку.
    pause
    exit /b 1
)
fltmc >nul 2>&1
if errorlevel 1 powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath $env:self" & exit /b
echo Установщик открывается. Это окно закроется вместе с ним.
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File "%~dp0install-apps-gui.ps1"
