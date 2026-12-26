@echo off
chcp 65001 >nul
title Kimi Code 提示词优化器（外挂守护窗口）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0launcher.ps1" %*
set "KPO_EXIT=%ERRORLEVEL%"
echo.
echo 守护已退出（退出码 %KPO_EXIT%）。这不会影响已打开的 Kimi Code 软件本身。
pause
