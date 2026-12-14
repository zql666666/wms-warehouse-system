@echo off
setlocal
REM ==========================================================================
REM  Start only the RuoYi Vue3 frontend (Vite dev server).
REM
REM  Used by start-all.bat. Kept as a separate script on purpose: relying on
REM  "start /D <dir>" to set the working directory proved flaky, while doing
REM  the cd inside the launched window is deterministic.
REM ==========================================================================

set "FRONTEND_DIR=%~dp0..\RuoYi-Cloud-master\RuoYi-Cloud-Vue3"

if not exist "%FRONTEND_DIR%\package.json" (
    echo [X] Frontend project not found: %FRONTEND_DIR%
    pause
    exit /b 1
)

if not exist "%FRONTEND_DIR%\node_modules" (
    echo [X] node_modules missing. Run: cd "%FRONTEND_DIR%" ^&^& npm install
    pause
    exit /b 1
)

cd /d "%FRONTEND_DIR%"
echo.
echo ============================================================
echo    RuoYi Vue3 frontend - starting Vite dev server
echo    Working directory: %CD%
echo    URL: http://localhost:8081
echo ============================================================
echo.
REM --strictPort matters: without it Vite silently moves to 8082/8083 when
REM 8081 is taken, and the caller would keep waiting for a port that never
REM opens. With it, Vite fails loudly and the reason is visible right here.
npm run dev -- --strictPort
echo.
echo [Frontend exited with code %errorlevel%]
pause
exit /b %errorlevel%
