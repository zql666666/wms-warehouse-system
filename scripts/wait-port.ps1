<#
.SYNOPSIS
    Reliable TCP port probe for the WMS start/stop batch scripts.

.DESCRIPTION
    netstat -ano is NOT reliable for this job on Windows: repeated calls on
    the same machine return different snapshots - the same listening socket
    can be reported twice, once, or not at all, and the row count drifts.
    Get-NetTCPConnection inherits the same flaky table.

    This helper performs a REAL TCP connect attempt instead, so the answer
    reflects what an application would actually experience.

    Exit code 0 = port accepts connections
    Exit code 1 = port refused / timed out within the budget

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File wait-port.ps1 -Port 8080 -TimeoutSec 180
#>
param(
    [Parameter(Mandatory = $true)][int]$Port,
    [int]$TimeoutSec = 180,
    [int]$IntervalMs = 1000
)

$deadline = (Get-Date).AddSeconds($TimeoutSec)

while ($true) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        # 800ms connect budget - localhost answers instantly, a closed port
        # gets an immediate RST
        if ($async.AsyncWaitHandle.WaitOne(800) -and $client.Connected) {
            Write-Output "PORT $Port OPEN"
            exit 0
        }
    } catch {
        # connection refused / unreachable - keep polling
    } finally {
        try { $client.Close() } catch { }
    }

    if ((Get-Date) -ge $deadline) {
        Write-Output "PORT $Port CLOSED (timeout ${TimeoutSec}s)"
        exit 1
    }
    Start-Sleep -Milliseconds $IntervalMs
}
