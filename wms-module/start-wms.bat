@echo off
REM ============================================================
REM  WMS 多线程控制后端 一键启动脚本
REM  说明：本工程默认想用 8080，但本机若依网关已占用 8080，
REM        故强制使用 9090 端口，避免冲突。
REM  用法：双击本文件，或在命令行执行 start-wms.bat
REM ============================================================

cd /d "%~dp0"
echo ============================================================
echo  [WMS] 正在启动多线程控制后端 (端口 9090) ...
echo  工作目录: %CD%
echo ============================================================
echo.

REM 若 9090 已被占用则提示（可选：自动杀掉旧进程）
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":9090 " ^| findstr "LISTENING"') do (
    echo [WMS] 检测到 9090 端口已被 PID %%a 占用，正在尝试关闭...
    taskkill /PID %%a /F >nul 2>&1
    timeout /t 2 >nul
)

REM 使用 Maven Wrapper 启动，显式指定端口（关键：避免 spring-boot:run 子 JVM 忽略 application.properties）
call mvnw.cmd spring-boot:run -Dspring-boot.run.arguments="--server.port=9090"

echo.
echo [WMS] 后端已停止。按任意键退出...
pause >nul
