<#
.SYNOPSIS
    Fast single-port TCP probe.

.DESCRIPTION
    Performs a real TCP connect attempt (not a netstat snapshot).
    Exit code 0 = port accepts connections, 1 = closed/refused.

    Why not netstat: repeated "netstat -ano" calls on the same machine return
    inconsistent snapshots - a listening socket may be listed twice, once, or
    not at all between two consecutive calls. This helper is deterministic.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File check-port.ps1 -Port 8080
#>
param(
    [Parameter(Mandatory = $true)][int]$Port,
    [int]$ConnectTimeoutMs = 800
)

$client = New-Object System.Net.Sockets.TcpClient
try {
    $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
    if ($async.AsyncWaitHandle.WaitOne($ConnectTimeoutMs) -and $client.Connected) {
        Write-Output "OPEN"
        exit 0
    }
} catch {
    # refused / unreachable
} finally {
    try { $client.Close() } catch { }
}
Write-Output "CLOSED"
exit 1
