@echo off
setlocal
title ROEYA Backend - Status
"%~dp0..\..\roeya_ai\.venv\Scripts\python.exe" "%~dp0launcher.py" status
set "ROEYA_RESULT=%ERRORLEVEL%"
echo.
if not defined ROEYA_LAUNCHER_NO_PAUSE pause
exit /b %ROEYA_RESULT%
