@echo off
set "JK=%~1"
set "JN=%~2"
if "%JK%"=="" set "JK=unknown"
if "%JN%"=="" set "JN=Job"
set N=0
:loop
set /a N=N+1
echo [%date% %time%] [%JN%] jobKey=%JK% heartbeat#%N% running
ping -n 4 127.0.0.1 >nul
goto loop
