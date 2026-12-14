<#
.SYNOPSIS
  WCS monitor backend: idempotent DB init (tables + menus), called by start-all.bat.

.DESCRIPTION
  - DB credentials read from local Nacos ruoyi-system-dev.yml first, fallback to params.
  - Runs idempotent SQL in order: thread tables -> monitor tables/cols -> menus -> conveyor table/menu.
  - reseed_jobs.sql is intentionally NOT run: it wipes wms_thread_job / wms_thread_log
    (demo-data reset only), must never run on every startup.
  - All SQL is re-runnable (CREATE TABLE IF NOT EXISTS / information_schema check / delete-then-insert).
#>
param(
    [string]$SqlDir       = "",
    [string]$MysqlExe     = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe",
    [string]$NacosUrl     = "http://127.0.0.1:8848/nacos/v1/cs/configs?dataId=ruoyi-system-dev.yml&group=DEFAULT_GROUP",
    [string]$DbName       = "ry-cloud",
    [string]$FallbackUser = "root",
    [string]$FallbackPwd  = ""
)

$ErrorActionPreference = "Continue"

function Say($msg) { Write-Host $msg }

# ---------- 1) Resolve DB credentials: Nacos first ----------
$user = $FallbackUser
$pwd  = $FallbackPwd
try {
    $cfg = (Invoke-WebRequest -Uri $NacosUrl -UseBasicParsing -TimeoutSec 12).Content
    # Slice near jdbc:mysql only, to avoid picking up Redis/other 'password'.
    $idx = $cfg.IndexOf('jdbc:mysql')
    $scope = if ($idx -ge 0) { $cfg.Substring($idx, [Math]::Min(600, $cfg.Length - $idx)) } else { $cfg }
    $mU = [regex]::Match($scope, '(?im)username:\s*(\S+)')
    $mP = [regex]::Match($scope, '(?im)password:\s*(\S+)')
    $mD = [regex]::Match($scope, 'jdbc:mysql://[^/]+/([A-Za-z0-9_\-]+)')
    if ($mU.Success) { $user = $mU.Groups[1].Value.Trim('"', "'") }
    if ($mP.Success) { $pwd  = $mP.Groups[1].Value.Trim('"', "'") }
    if ($mD.Success) { $DbName = $mD.Groups[1].Value }
    Say "  [..] DB account resolved from Nacos: $user@$DbName"
} catch {
    Say "  [!] Nacos config read failed, using fallback account: $($_.Exception.Message)"
}

# ---------- 2) Preflight ----------
if (-not (Test-Path $MysqlExe)) {
    Say "  [X] mysql.exe not found: $MysqlExe"
    exit 2
}
if ([string]::IsNullOrWhiteSpace($SqlDir)) {
    $SqlDir = Join-Path (Split-Path -Parent $PSScriptRoot) "wms-module\sql"
}
if (-not (Test-Path $SqlDir)) {
    Say "  [X] SQL directory not found: $SqlDir"
    exit 2
}

# ---------- 3) Idempotent execution ----------
# Order matters: create tables -> base menus -> conveyor menu last.
# Reversing would let the base-menu 'BETWEEN 2100 AND 2199' delete wipe 2104/2142.
$sqlFiles = @(
    'wms_thread_job.sql',
    'wcs_monitor_tables.sql',
    'wcs_monitor_menu.sql',
    'wcs_conveyor_pallet.sql'
)

# Pass password via env var: no plaintext on command line, no special-char escaping issues.
$env:MYSQL_PWD = $pwd
$fail = 0
foreach ($f in $sqlFiles) {
    $path = Join-Path $SqlDir $f
    if (-not (Test-Path $path)) {
        Say "  [!] skipped, file missing: $f"
        continue
    }
    $cmdline = "`"$MysqlExe`" -h127.0.0.1 -u$user --default-character-set=utf8mb4 --database=$DbName < `"$path`""
    $output = & cmd /c $cmdline 2>&1
    $errLines = @($output | Where-Object { $_ -match '(?i)error' })
    if ($LASTEXITCODE -ne 0 -or $errLines.Count -gt 0) {
        Say "  [X] $f failed"
        foreach ($ln in $errLines) { Say "      $ln" }
        $fail++
    } else {
        Say "  [OK] $f"
    }
}
Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue

if ($fail -gt 0) {
    Say "  [!] $fail SQL file(s) failed - check MySQL / account privilege."
    exit 1
}
Say "  [OK] Database schema & menus are up to date."
exit 0
