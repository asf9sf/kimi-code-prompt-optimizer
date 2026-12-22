@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
set "BASH_EXE="

if exist "%ProgramFiles%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles(x86)%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" set "BASH_EXE=%LOCALAPPDATA%\Programs\Git\bin\bash.exe"

if not defined BASH_EXE (
  for /f "delims=" %%i in ('where git.exe 2^>nul') do (
    if not defined BASH_EXE (
      if exist "%%~dpi..\bin\bash.exe" set "BASH_EXE=%%~dpi..\bin\bash.exe"
    )
  )
)

if not defined BASH_EXE (
  echo [ERROR] Git for Windows bash.exe not found. Please install Git for Windows first.
  exit /b 1
)

if "%~1"=="" (
  "%BASH_EXE%" "%SCRIPT_DIR%revert-patch.sh"
) else (
  "%BASH_EXE%" "%SCRIPT_DIR%revert-patch.sh" "%~1"
)
exit /b %errorlevel%
