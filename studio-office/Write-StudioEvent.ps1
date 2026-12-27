[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$')][string]$TaskId,
    [Parameter(Mandatory)][ValidateSet('manager','entwickler','pruefer','technical_artist','game_designer','ui_designer','asset_creator')][string]$Agent,
    [Parameter(Mandatory)][ValidateSet('working','waiting','meeting','done','problem','unknown')][string]$Status,
    [Parameter(Mandatory)][string]$Description,
    [string[]]$Files = @(),
    [string[]]$Tests = @(),
    [string[]]$Problems = @(),
    [string]$HandoffTo = '',
    [string]$Screenshot = '',
    [string]$LogPath = ''
)
$ErrorActionPreference = 'Stop'
$agents = @('manager','entwickler','pruefer','technical_artist','game_designer','ui_designer','asset_creator')
if ($HandoffTo -and ($HandoffTo -notin $agents -or $HandoffTo -eq $Agent)) {
    throw 'HandoffTo muss eine andere bekannte Rolle sein.'
}
if ($Status -eq 'meeting' -and -not $HandoffTo) { throw 'meeting benötigt HandoffTo.' }
if ($Screenshot) {
    $Screenshot = $Screenshot.Replace('\', '/')
    if ($Screenshot -notmatch '^reports/evidence/[A-Za-z0-9_ ./-]+\.(png|jpg)$' -or $Screenshot.Contains('..')) {
        throw 'Screenshot muss ein relativer PNG/JPG-Pfad unter reports/evidence sein.'
    }
}
function Assert-SafeSummary([string]$Value, [int]$Limit) {
    if ([string]::IsNullOrWhiteSpace($Value) -or $Value.Length -gt $Limit -or $Value -match '[\r\n\x00-\x08]') {
        throw "Nur kurze einzeilige Angaben bis $Limit Zeichen verwenden."
    }
    if ($Value -match '(?i)(-----BEGIN .*PRIVATE KEY|Bearer\s+\S+|(?:gh[pousr]_|github_pat_|sk-)[A-Za-z0-9_-]{12,}|eyJ[A-Za-z0-9_-]{15,}\.|(?:password|passwd|api[_-]?key|token|secret)\s*[:=]\s*\S+)') {
        throw 'Mögliche Zugangsdaten erkannt. Keine Geheimnisse protokollieren.'
    }
}
Assert-SafeSummary $Description 240
foreach ($group in @(@{ Values = $Files; Limit = 160 }, @{ Values = $Tests; Limit = 180 }, @{ Values = $Problems; Limit = 180 })) {
    if ($group.Values.Count -gt 12) { throw 'Höchstens zwölf Einträge pro Liste.' }
    foreach ($value in $group.Values) { Assert-SafeSummary $value $group.Limit }
}
if ($Screenshot) { Assert-SafeSummary $Screenshot 200 }
$entry = [ordered]@{
    timestamp = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
    task_id = $TaskId
    agent = $Agent
    status = $Status
    description = $Description.Trim()
    files = @($Files)
    tests = @($Tests)
    problems = @($Problems)
    handoff_to = $HandoffTo
    screenshot = $Screenshot
}
if (-not $LogPath) { $LogPath = Join-Path $PSScriptRoot 'data/events.jsonl' }
$fullPath = [IO.Path]::GetFullPath($LogPath)
[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($fullPath)) | Out-Null
$utf8 = [Text.UTF8Encoding]::new($false)
$bytes = $utf8.GetBytes((ConvertTo-Json -InputObject $entry -Depth 4 -Compress) + [char]10)
$stream = $null
for ($attempt = 0; $attempt -lt 20; $attempt++) {
    try {
        $stream = [IO.File]::Open($fullPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
        break
    } catch [IO.IOException] {
        if ($attempt -eq 19) { throw }
        Start-Sleep -Milliseconds 50
    }
}
try {
    # Separate any interrupted prior write from this complete record.
    if ($stream.Length -gt 0) {
        $stream.Position = $stream.Length - 1
        $lastByte = $stream.ReadByte()
        $stream.Position = $stream.Length
        if ($lastByte -ne 10) { $stream.WriteByte(10) }
    }
    $stream.Position = $stream.Length
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
} finally {
    $stream.Dispose()
}
Write-Output "Studio-Ereignis $TaskId für $Agent geschrieben."
if (-not $PSBoundParameters.ContainsKey('LogPath') -and $Agent -eq 'manager' -and $Status -eq 'working') {
    try {
        & (Join-Path $PSScriptRoot 'Start-StudioOffice.ps1') -Quiet
    } catch {
        Write-Warning "Studio Office konnte nicht geöffnet werden. $($_.Exception.Message)"
    }
}
