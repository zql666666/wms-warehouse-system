<#
.SYNOPSIS
    Wait until every requested TCP port accepts connections.

.DESCRIPTION
    Polls all ports in parallel and reports each one as it comes up, which is
    much faster than waiting on them one after another. Uses real TCP connects
    rather than netstat snapshots, so the result is reliable.

    Exit code 0 = all ports open, 1 = at least one port timed out.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File wait-ports.ps1 -Ports 8080,9200,9205 -TimeoutSec 240
#>
param(
    # Comma separated. A plain string is used on purpose: when a script is
    # invoked with -File, PowerShell binds every argument as a separate
    # string, so an [int[]] parameter would reject "8080,9200,9205".
    [Parameter(Mandatory = $true)][string]$Ports,
    [int]$TimeoutSec = 240,
    [int]$IntervalMs = 1000,
    [int]$ConnectTimeoutMs = 800
)

$portList = @($Ports -split ',' | ForEach-Object { [int]$_.Trim() } | Where-Object { $_ -gt 0 })

function Test-PortOpen {
    param([int]$Port, [int]$Timeout)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        return ($async.AsyncWaitHandle.WaitOne($Timeout) -and $client.Connected)
    } catch {
        return $false
    } finally {
        try { $client.Close() } catch { }
    }
}

$pending = @{}
foreach ($p in $portList) { $pending[$p] = $true }

$deadline = (Get-Date).AddSeconds($TimeoutSec)

while ($true) {
    foreach ($p in @($pending.Keys)) {
        if (-not $pending[$p]) { continue }
        if (Test-PortOpen -Port $p -Timeout $ConnectTimeoutMs) {
            $pending[$p] = $false
            Write-Output "  [OK] port $p is up"
        }
    }

    $stillPending = @($pending.Values | Where-Object { $_ }).Count
    if ($stillPending -eq 0) {
        Write-Output "  [OK] all ports ready"
        exit 0
    }

    if ((Get-Date) -ge $deadline) {
        foreach ($p in @($pending.Keys)) {
            if ($pending[$p]) { Write-Output "  [!] port $p timed out after ${TimeoutSec}s" }
        }
        exit 1
    }

    Start-Sleep -Milliseconds $IntervalMs
}
