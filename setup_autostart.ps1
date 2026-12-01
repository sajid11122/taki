# setup_autostart.ps1 - one-time setup: register the scheduled task
# "SPYRO ExE Bot" so the bot starts at logon/boot and watchdog.ps1 keeps
# it alive. Safe to re-run (overwrites the task).
#
#   powershell -ExecutionPolicy Bypass -File setup_autostart.ps1
#
$ErrorActionPreference = "Stop"
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $dir) { $dir = $PSScriptRoot }
$wd = Join-Path $dir "watchdog.ps1"
if (-not (Test-Path $wd)) { throw "watchdog.ps1 not found next to this script" }

$taskName = "SPYRO ExE Bot"
$psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$psArg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$wd`""

$action = New-ScheduledTaskAction -Execute $psExe -Argument $psArg -WorkingDirectory $dir
$triggerLogon = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -MultipleInstances IgnoreNew `
    -RestartCount 5 -RestartInterval (New-TimeSpan -Minutes 1)

# try logon + boot triggers; some environments block boot triggers for
# standard users - fall back to logon-only in that case
$registered = $false
try {
    $triggerBoot = New-ScheduledTaskTrigger -AtStartup
    Register-ScheduledTask -TaskName $taskName -Action $action `
        -Trigger @($triggerLogon, $triggerBoot) -Settings $settings -Force | Out-Null
    $registered = $true
} catch {
    Write-Host "[!] boot trigger refused: $($_.Exception.Message)"
}
if (-not $registered) {
    Register-ScheduledTask -TaskName $taskName -Action $action `
        -Trigger $triggerLogon -Settings $settings -Force | Out-Null
}

# kill any watchdog left over from a previous run, then start fresh
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like "*watchdog.ps1*" } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Start-ScheduledTask -TaskName $taskName
Write-Host "[+] task '$taskName' registered and started."
Write-Host "[+] watchdog will bring the bot up within seconds (log: bot.err.log)"
