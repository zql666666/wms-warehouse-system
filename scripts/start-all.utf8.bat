@echo off
setlocal EnableDelayedExpansion
title [WMS] RuoYi Cloud - One-Click Startup

REM ==========================================================================
REM  WMS / RuoYi Cloud Microservices - One-Click Startup Script
REM  ------------------------------------------------------------------------
REM  Startup order:
REM    MySQL -> Redis -> Nacos -> DB init -> Gateway / Auth / System / WMS -> Vue3
REM
REM  DB init auto-creates the WCS monitor tables + menus via init-database.ps1
REM  (idempotent, credentials read from Nacos). Safe to run every time.
REM
REM  The four microservices and the frontend are launched in parallel and the
REM  script then waits for all of their ports at once, so total startup time
REM  is governed by the slowest service rather than the sum of all of them.
REM
REM  Features:
REM    * Idempotent  - services already listening are skipped, no duplicate procs
REM    * Preflight   - validates JDK / Maven / Node / project dirs before launch
REM    * Health gate - each service must actually accept TCP before moving on
REM    * Isolated    - each service gets its own console window for log review
REM
REM  IMPORTANT - file encoding:
REM    This file MUST be saved as ANSI/GBK (code page 936), NOT UTF-8.
REM    cmd.exe decodes .bat with the system OEM code page; a UTF-8 file with
REM    Chinese text gets mis-decoded and cmd splits the line mid-statement.
REM    Do NOT add "chcp 65001" here - that is what breaks it.
REM    Authored as UTF-8 in scripts\start-all.utf8.bat, released via
REM    scripts\rebuild-bat.py  ->  start-all.bat (GBK).
REM ==========================================================================

REM ============================== Path config ===============================
set "BASE_DIR=%~dp0"
set "PS_DIR=%BASE_DIR%scripts\"
set "JAVA_HOME=C:\Program Files\Microsoft\jdk-17.0.12.7-hotspot"
set "REDIS_DIR=D:\Redis\Redis-x64-3.0.504"
set "NACOS_DIR=D:\nacos\nacos-server-2.3.2\nacos\bin"
set "BACKEND_DIR=%BASE_DIR%RuoYi-Cloud-master\RuoYi-Cloud-master"
set "FRONTEND_DIR=%BASE_DIR%RuoYi-Cloud-master\RuoYi-Cloud-Vue3"
set "MYSQL_SERVICE=MySQL80"

REM ============================== Port config ===============================
set "P_REDIS=6379"
set "P_NACOS=8848"
set "P_GATEWAY=8080"
set "P_AUTH=9200"
set "P_SYSTEM=9201"
set "P_WMS=9205"
set "P_FRONTEND=8081"

REM ==== Critical: wipe IDE-injected port env vars ====
REM Spring Boot relaxed binding maps SERVER__PORT to server.port. If it is
REM not cleared, every microservice grabs the same random port and dies.
set "SERVER__PORT="
set "SERVER_PORT="

set "LOG_DIR=%BASE_DIR%logs"
if not exist "%LOG_DIR%" md "%LOG_DIR%" >nul 2>&1

call :main
exit /b 0


REM ================================ Main flow ================================
:main
echo.
echo  ============================================================
echo    WMS / RuoYi Cloud   One-Click Startup
echo  ============================================================
echo.

REM ---------- Stage 0: preflight ----------
echo  [0/6] Preflight check ...
call :check_env
if errorlevel 1 (
    echo.
    echo  [X] Preflight failed. Fix the items above and run again.
    echo.
    pause
    exit /b 1
)
echo        [OK] Preflight passed
echo.

REM ---------- Stage 1: MySQL ----------
REM  The service is probed through its TCP port rather than "sc query": the
REM  port tells us what actually matters, and it avoids depending on the
REM  service-control utilities.
echo  [1/6] Starting MySQL ...
call :is_up 3306
if errorlevel 1 (
    echo        [..] MySQL is not reachable - starting service "%MYSQL_SERVICE%" ...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Service -Name '%MYSQL_SERVICE%' -ErrorAction SilentlyContinue"
    powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%wait-ports.ps1" -Ports 3306 -TimeoutSec 60
    if errorlevel 1 (
        echo        [!] MySQL did not come up - start the service manually and re-run
    ) else (
        echo        [OK] MySQL ready
    )
) else (
    echo        [OK] MySQL already running
)
echo.

REM ---------- Stage 2: Redis ----------
echo  [2/6] Starting Redis ...
call :is_up %P_REDIS%
if errorlevel 1 (
    if exist "%REDIS_DIR%\redis-server.exe" (
        start "Redis" /D "%REDIS_DIR%" cmd /k "redis-server.exe redis.windows.conf"
        echo        [..] Launch command sent, waiting for port %P_REDIS% ...
        powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%wait-ports.ps1" -Ports %P_REDIS% -TimeoutSec 30
        if errorlevel 1 (
            echo        [X] Redis startup timed out ^(30s^)
        ) else (
            echo        [OK] Redis ready
        )
    ) else (
        echo        [X] redis-server.exe not found - check REDIS_DIR
    )
) else (
    echo        [OK] Redis already running
)
echo.

REM ---------- Stage 3: Nacos ----------
echo  [3/6] Starting Nacos ...
call :is_up %P_NACOS%
if errorlevel 1 (
    if exist "%NACOS_DIR%\startup.cmd" (
        start "Nacos" /D "%NACOS_DIR%" cmd /k "set SERVER_PORT=%P_NACOS% && startup.cmd -m standalone"
        echo        [..] Launch command sent, waiting for Nacos ^(first boot is slow^) ...
        powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%wait-ports.ps1" -Ports %P_NACOS% -TimeoutSec 120
        if errorlevel 1 (
            echo        [X] Nacos startup timed out ^(120s^)
        ) else (
            echo        [OK] Nacos ready
        )
    ) else (
        echo        [X] startup.cmd not found - check NACOS_DIR
    )
) else (
    echo        [OK] Nacos already running
)
echo.

REM ---------- Stage 4: initialize database (tables + menus) ----------
REM  Needs Nacos up (reads DB credentials from its config). Idempotent.
echo  [4/6] Initializing database schema and menus ...
if exist "%PS_DIR%init-database.ps1" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%init-database.ps1"
    if errorlevel 1 (
        echo        [!] DB init reported errors - see lines above
    ) else (
        echo        [OK] Database ready
    )
) else (
    echo        [X] init-database.ps1 not found - check %PS_DIR%
)
echo.

REM ---------- Stage 5: backend microservices (launched in parallel) ----------
echo  [5/6] Starting backend microservices ...
call :start_service "Gateway" %P_GATEWAY% "ruoyi-gateway"
call :start_service "Auth"    %P_AUTH%    "ruoyi-auth"
call :start_service "System"  %P_SYSTEM%  "ruoyi-modules/ruoyi-system"
call :start_service "WMS"     %P_WMS%     "ruoyi-modules/ruoyi-wms"
echo.

REM ---------- Stage 6: frontend ----------
echo  [6/6] Starting Vue3 frontend ...
call :is_up %P_FRONTEND%
if errorlevel 1 (
    REM A dev server left over from an earlier run may still be holding
    REM 8081 - and because Vite falls forward to 8082/8083 when a port is
    REM busy, the port we wait for later would never open. Clear any
    REM leftover owner of the frontend port range first.
    powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%kill-ports.ps1" -Ports %P_FRONTEND%,8082,8083 >nul 2>&1
    if exist "%PS_DIR%start-frontend.bat" (
        start "Frontend" cmd /k ""%PS_DIR%start-frontend.bat""
        echo        [..] Launch command sent
    ) else (
        echo        [X] start-frontend.bat not found - check %PS_DIR%
    )
) else (
    echo        [OK] Frontend already running
)
echo.

REM ---------- Wait for everything to come up ----------
echo  Waiting for all services to accept connections ...
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%wait-ports.ps1" -Ports %P_GATEWAY%,%P_AUTH%,%P_SYSTEM%,%P_WMS%,%P_FRONTEND% -TimeoutSec 240
if errorlevel 1 (
    echo        [!] Some services did not come up - check their windows for logs
) else (
    echo        [OK] All services are up
)
echo.

REM ---------- Summary ----------
echo  ============================================================
echo    Startup complete
echo  ============================================================
echo.
echo    Frontend        : http://localhost:%P_FRONTEND%
echo    Gateway         : http://localhost:%P_GATEWAY%
echo    WMS service     : http://localhost:%P_WMS%
echo    Nacos console   : http://localhost:%P_NACOS%/nacos
echo.
echo    Menus           : log in, then use the "ZongKong" menu group:
echo                      monitor / task / PLC / log / conveyor map
echo.
echo    Tip: on a cold start Maven downloads dependencies - a window
echo         stuck on "Downloading" is normal. If a service did not
echo         come up, switch to that window and read its log.
echo.
pause
goto :eof


REM ============================ Sub: preflight ==============================
:check_env
set "FAILED=0"
if not exist "%JAVA_HOME%\bin\java.exe" (
    echo        [X] JDK not found: %JAVA_HOME%
    set "FAILED=1"
)
if not exist "%BACKEND_DIR%\pom.xml" (
    echo        [X] Backend project not found: %BACKEND_DIR%
    set "FAILED=1"
)
if not exist "%FRONTEND_DIR%\package.json" (
    echo        [X] Frontend project not found: %FRONTEND_DIR%
    set "FAILED=1"
)
if not exist "%PS_DIR%wait-ports.ps1" (
    echo        [X] Helper script not found: %PS_DIR%wait-ports.ps1
    set "FAILED=1"
)
if not exist "%PS_DIR%init-database.ps1" (
    echo        [X] Helper script not found: %PS_DIR%init-database.ps1
    set "FAILED=1"
)
where mvn >nul 2>&1
if errorlevel 1 (
    echo        [X] mvn not found - install Maven and add it to PATH
    set "FAILED=1"
)
where node >nul 2>&1
if errorlevel 1 (
    echo        [X] node not found - install Node.js and add it to PATH
    set "FAILED=1"
)
where powershell >nul 2>&1
if errorlevel 1 (
    echo        [X] powershell not found - it is required for port probing
    set "FAILED=1"
)
if "%FAILED%"=="1" exit /b 1
exit /b 0


REM ====================== Sub: start one microservice =======================
REM  %1=window title  %2=port  %3=maven module path
REM  Only the launch command is dispatched here - readiness is confirmed
REM  later by a single combined wait, so the services boot in parallel.
:start_service
set "SVC_TITLE=%~1"
set "SVC_PORT=%~2"
set "SVC_MODULE=%~3"

call :is_up %SVC_PORT%
if not errorlevel 1 (
    echo        [OK] %SVC_TITLE% already running ^(port %SVC_PORT%^)
    exit /b 0
)
start "%SVC_TITLE%" /D "%BACKEND_DIR%" cmd /k "set SERVER_PORT=%SVC_PORT% && mvn spring-boot:run -pl %SVC_MODULE%"
echo        [..] %SVC_TITLE% launched ^(port %SVC_PORT%^)
exit /b 0


REM ================== Sub: is a port accepting connections? ==================
REM  %1=port -> errorlevel 0 = open, 1 = closed
REM
REM  This uses a real TCP connect attempt (scripts\check-port.ps1) instead of
REM  netstat: repeated "netstat -ano" calls return inconsistent snapshots on
REM  Windows - the same listening socket can be reported twice, once, or not
REM  at all between two consecutive calls - so netstat cannot be trusted for
REM  a start/stop gate.
:is_up
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_DIR%check-port.ps1" -Port %~1 >nul 2>&1
exit /b %errorlevel%
