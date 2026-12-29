@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
echo ============================================================================
echo  ANSYS Automation Setup (portable, ANSYS 2020 R1 - 2027 R1)
echo ============================================================================
echo.
echo Tip: you can pass options, for example:
echo   Setup-AnsysAuto.bat -License 1055@localhost -SmokeTest
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Setup-AnsysAuto.ps1" %*
set "RC=%ERRORLEVEL%"
echo.
if not "%RC%"=="0" (
    echo [ERROR] Setup exited with code %RC%. See the log under the work directory.
) else (
    echo [OK] Setup finished. Open a NEW terminal to use the configured environment.
)
echo.
pause
exit /b %RC%
