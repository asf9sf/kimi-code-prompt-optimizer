@echo off
chcp 65001 >nul
echo. > "%~dp0stop.flag"
echo 已发送停止信号。后台守护会在 3 秒内自行退出，已打开的 Kimi Code 继续正常运行（不受任何影响）。
timeout /t 4 >nul
del "%~dp0stop.flag" >nul 2>&1
