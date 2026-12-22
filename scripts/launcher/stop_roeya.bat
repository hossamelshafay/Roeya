@echo off
setlocal
title ROEYA Backend - Stop
"%~dp0..\..\roeya_ai\.venv\Scripts\python.exe" "%~dp0launcher.py" stop
set "ROEYA_RESULT=%ERRORLEVEL%"
echo.
if not defined ROEYA_LAUNCHER_NO_PAUSE pause
exit /b %ROEYA_RESULT%
