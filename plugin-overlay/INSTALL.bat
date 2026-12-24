@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set RC=%ERRORLEVEL%
echo.
if not "%RC%"=="0" (
  echo 安装未完成，退出码 %RC%。请查看上面的中文提示。
) else (
  echo 按任意键退出...
)
pause >nul
exit /b %RC%
