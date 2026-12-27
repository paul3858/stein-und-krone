[CmdletBinding()]
param([switch]$Quiet)

$ErrorActionPreference = 'Stop'
$office = [IO.Path]::GetFullPath($PSScriptRoot)
$app = Join-Path $office 'app'
$state = Join-Path $office 'data/office-instance.json'
$heartbeat = Join-Path $office 'data/office-heartbeat.json'
$candidates = @()
if ($env:GODOT_BIN) { $candidates += $env:GODOT_BIN }
foreach ($name in @('godot.exe','godot4.exe')) {
    $command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue
    if ($command) { $candidates += $command.Source }
}
$candidates += (Join-Path $env:USERPROFILE 'Downloads/Godot_v4.7.1-stable_win64.exe (1)/Godot_v4.7.1-stable_win64.exe')
$godot = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $godot) { throw 'Godot 4.7 nicht gefunden. GODOT_BIN auf die vollständige EXE setzen.' }

# Serialize launches for this project. A PID is reused only when its start time
# and executable match the recorded process.
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $digest = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($office.ToLowerInvariant()))).Replace('-','')
} finally { $sha.Dispose() }
$mutex = [Threading.Mutex]::new($false, ('Local\SteinKroneStudioOffice-' + $digest.Substring(0, 20)))
$acquired = $false
try {
    try { $acquired = $mutex.WaitOne(5000) } catch [Threading.AbandonedMutexException] { $acquired = $true }
    if (-not $acquired) { throw 'Studio-Office-Start ist bereits aktiv.' }
    if (Test-Path -LiteralPath $heartbeat) {
        $age = [DateTime]::UtcNow - (Get-Item -LiteralPath $heartbeat).LastWriteTimeUtc
        if ($age.TotalSeconds -ge 0 -and $age.TotalSeconds -lt 15) {
            if (-not $Quiet) { Write-Output 'Studio Office läuft bereits.' }
            return
        }
    }
    if (Test-Path -LiteralPath $state) {
        try {
            $record = Get-Content -LiteralPath $state -Raw | ConvertFrom-Json
            $running = Get-Process -Id ([int]$record.pid) -ErrorAction Stop
            if ($running.Path -eq $record.exe -and $running.StartTime.ToUniversalTime().Ticks.ToString() -eq $record.start_ticks) {
                if (-not $Quiet) { Write-Output 'Studio Office läuft bereits.' }
                return
            }
        } catch { } # Missing, obsolete or unreadable instance record.
    }
    $godot = (Resolve-Path -LiteralPath $godot).Path
    # Keep Godot's user data local to Studio Office, including in restricted
    # environments. Restore the caller's environment after spawning.
    $runtime = Join-Path $office 'data/runtime'
    $roaming = Join-Path $runtime 'appdata'
    $local = Join-Path $runtime 'localappdata'
    [IO.Directory]::CreateDirectory($roaming) | Out-Null
    [IO.Directory]::CreateDirectory($local) | Out-Null
    $oldAppData = $env:APPDATA
    $oldLocalAppData = $env:LOCALAPPDATA
    try {
        $env:APPDATA = $roaming
        $env:LOCALAPPDATA = $local
        $process = Start-Process -FilePath $godot -ArgumentList @('--path', ('"' + $app + '"'), '--rendering-method', 'gl_compatibility') -PassThru
    } finally {
        $env:APPDATA = $oldAppData
        $env:LOCALAPPDATA = $oldLocalAppData
    }
    $record = [ordered]@{
        pid = $process.Id
        exe = $godot
        start_ticks = $process.StartTime.ToUniversalTime().Ticks.ToString()
    }
    [IO.Directory]::CreateDirectory((Split-Path $state)) | Out-Null
    [IO.File]::WriteAllText($state, (ConvertTo-Json $record -Compress), [Text.UTF8Encoding]::new($false))
    if (-not $Quiet) { Write-Output "Studio Office gestartet (PID $($process.Id))." }
} finally {
    if ($acquired) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
