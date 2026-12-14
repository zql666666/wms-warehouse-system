@echo off
setlocal EnableDelayedExpansion
title [WMS] RuoYi Cloud - One-Click Shutdown

REM ==========================================================================
REM  WMS / RuoYi Cloud Microservices - One-Click Shutdown Script
REM  ------------------------------------------------------------------------
REM  Shutdown order:
REM    managed worker threads -> service windows -> leftover port owners
REM
REM  IMPORTANT - file encoding:
REM    Save as ANSI/GBK (code page 936), NOT UTF-8, and do NOT add
REM    "chcp 65001". Authored as scripts\stop-all.utf8.bat and released
REM    via scripts\rebuild-bat.py -> stop-all.bat (GBK).
REM ==========================================================================

set "BASE_DIR=%~dp0"
set "PS_DIR=%BASE_DIR%scripts\"

set "P_REDIS=6379"
set "P_NACOS=8848"
set "P_GATEWAY=8080"
set "P_AUTH=9200"
set "P_SYSTEM=9201"
set "P_WMS=9205"
set "P_FRONTEND=8081"
set "P_STANDALONE=9090"

echo.
echo  ============================================================
echo    WMS / RuoYi Cloud   One-Click Shutdown
echo  ============================================================
echo.

REM ---------- Step 1: gracefully stop managed worker threads ----------
echo  [1/4] Stopping managed background threads ...
curl -s -m 10 -X POST "http://localhost:%P_WMS%/thread/stopAll" >nul 2>&1
if errorlevel 1 (
    echo        [!] stopAll API unreachable - service may already be down
) else (
    echo        [OK] stopAll dispatched
)
ping -n 3 127.0.0.1 >nul
echo.

REM ---------- Step 2: close service windows ----------
echo  [2/4] Closing service windows ...
for %%T in (Frontend Gateway Auth System WMS Nacos Redis) do (
    taskkill /FI "WINDOWTITLE eq %%T" /T /F >nul 2>&1
)
echo        [OK] Windows closed
echo.

REM ---------- Step 3: kill anything still holding a port ----------
echo  [3/4] Killing leftover port owners ...
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%kill-ports.ps1" -Ports %P_FRONTEND%,%P_STANDALONE%,%P_WMS%,%P_SYSTEM%,%P_AUTH%,%P_GATEWAY%,%P_NACOS%,%P_REDIS%
echo.

REM ---------- Step 4: summary ----------
echo  [4/4] Shutdown complete
echo.
echo  Note: thread states in the database are reconciled back to STOPPED
echo        automatically the next time the WMS service starts.
echo.
pause
exit /b 0
