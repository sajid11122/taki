# watchdog.ps1 - keeps index.py running forever.
# Started by the "SPYRO ExE Bot" scheduled task (see setup_autostart.ps1).
# Loop: if no python process is running index.py, start one (hidden,
# logs redirected to bot.log / bot.err.log). Never exits on its own.
param(
    [string]$Python = "",
    [int]$IntervalSec = 30
)

$botDir = $PSScriptRoot
if (-not $botDir) { $botDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
$outLog = Join-Path $botDir "bot.log"
$errLog = Join-Path $botDir "bot.err.log"
$wdLog  = Join-Path $botDir "watchdog.log"

function Resolve-Python {
    if ($Python -and (Test-Path $Python)) { return $Python }
    # known portable install first, then PATH (skip the WindowsApps store stub)
    $known = Join-Path $env:LOCALAPPDATA "Programs\Python313z\python.exe"
    if (Test-Path $known) { return $known }
    $c = Get-Command python.exe -ErrorAction SilentlyContinue
    if ($c -and $c.Source -notlike "*WindowsApps*") { return $c.Source }
    return $null
}

function Write-Wd([string]$msg) {
    try {
        "{0} {1}" -f (Get-Date -Format s), $msg |
            Out-File -FilePath $wdLog -Append -Encoding utf8
    } catch { }
}

Write-Wd "watchdog started (python=$(Resolve-Python))"

while ($true) {
    try {
        $alive = Get-CimInstance Win32_Process -Filter "Name LIKE 'python%'" -ErrorAction SilentlyContinue |
                 Where-Object { $_.CommandLine -like "*index.py*" }
        if (-not $alive) {
            $py = Resolve-Python
            if ($py) {
                Start-Process -FilePath $py -ArgumentList "index.py" `
                    -WorkingDirectory $botDir -WindowStyle Hidden `
                    -RedirectStandardOutput $outLog `
                    -RedirectStandardError $errLog | Out-Null
                Write-Wd "started index.py ($py)"
            } else {
                Write-Wd "python not found - retrying"
            }
        }
    } catch {
        Write-Wd "error: $($_.Exception.Message)"
    }
    Start-Sleep -Seconds $IntervalSec
}
