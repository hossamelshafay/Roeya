@echo off
setlocal
title ROEYA Backend - Start
set "ROEYA_PYTHON=%~dp0..\..\roeya_ai\.venv\Scripts\python.exe"
if not exist "%ROEYA_PYTHON%" (
  echo Existing ROEYA Python environment was not found. No packages will be installed.
  pause
  exit /b 1
)
"%ROEYA_PYTHON%" "%~dp0launcher.py" start %*
set "ROEYA_RESULT=%ERRORLEVEL%"
echo.
echo Launcher exit code: %ROEYA_RESULT%
echo Use status_roeya.bat to inspect or stop_roeya.bat to shut down.
if not defined ROEYA_LAUNCHER_NO_PAUSE pause
exit /b %ROEYA_RESULT%
