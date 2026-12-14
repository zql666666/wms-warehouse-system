<#
.SYNOPSIS
    Kill whatever process is listening on the given TCP ports.

.DESCRIPTION
    Three Windows quirks drive the design here:

      1. A real TCP connect is the only ground truth for "is this port
         open". netstat and Get-NetTCPConnection both misreport: netstat
         can omit an actively listening socket from one snapshot to the
         next, and the CIM provider reports listening sockets as CloseWait
         or with an unconvertible state value, which is why
         "Get-NetTCPConnection -State Listen" finds nothing.

      2. The state column is therefore never trusted. A listening socket is
         identified structurally instead: its foreign address is 0.0.0.0:0
         or [::]:0, i.e. it has no peer. That is a literal value in the
         output, not an enum, so it does not suffer the same flakiness.

      3. Because netstat can miss a socket for a snapshot, the lookup is
         retried a few times before giving up.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File kill-ports.ps1 -Ports 8080,9205
#>
param(
    # Comma separated - see the note in wait-ports.ps1 about -File argument
    # binding and why an [int[]] parameter would not work here.
    [Parameter(Mandatory = $true)][string]$Ports
)

$portList = @($Ports -split ',' | ForEach-Object { [int]$_.Trim() } | Where-Object { $_ -gt 0 })

function Test-PortOpen {
    param([int]$Port, [int]$Timeout = 800)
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

function Get-ListenerPids {
    param([int]$Port)

    # netstat can miss a socket for a single snapshot - retry a few times.
    for ($i = 0; $i -lt 5; $i++) {
        $found = New-Object System.Collections.Generic.HashSet[int]
        foreach ($line in (& netstat -ano -p TCP 2>$null)) {
            $parts = @($line -split '\s+' | Where-Object { $_ -ne '' })
            if ($parts.Count -lt 5 -or $parts[0] -ne 'TCP') { continue }
            $local  = $parts[1]
            $remote = $parts[2]
            try {
                $lport = [int](($local  -split ':')[-1])
                $rport = [int](($remote -split ':')[-1])
                $procId = [int]$parts[4]
            } catch { continue }
            # foreign port 0 => listening socket (no peer attached)
            if ($lport -eq $Port -and $rport -eq 0 -and $procId -gt 0) {
                [void]$found.Add($procId)
            }
        }
        if ($found.Count -gt 0) { return @($found) }
        Start-Sleep -Milliseconds 300
    }

    # Fallback: CIM without the broken -State filter, matched structurally.
    $fallback = New-Object System.Collections.Generic.HashSet[int]
    try {
        foreach ($c in @(Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue)) {
            $procId = $c.OwningProcess
            if ($procId -gt 0) { [void]$fallback.Add([int]$procId) }
        }
    } catch { }
    return @($fallback)
}

foreach ($port in $portList) {
    if (-not (Test-PortOpen -Port $port)) {
        Write-Output "  - port $port : not listening"
        continue
    }
    $pids = @(Get-ListenerPids -Port $port)
    if ($pids.Count -eq 0) {
        Write-Output "  - port $port : open but owner PID not resolved"
        continue
    }
    foreach ($procId in $pids) {
        Write-Output "  - port $port : killing PID $procId"
        & taskkill /F /T /PID $procId 2>&1 | Out-Null
    }
}
exit 0
