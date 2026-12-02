# Installs the freshly built Setup silently, lets the app start, then shows the sign-in task
# and the Run key so we can see "Start with Windows" moved to the task.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$setup = Join-Path (Split-Path $root -Parent) 'Installers\Output\VagiiMouse-Setup.exe'
Get-Process VagiiMouse -ErrorAction SilentlyContinue | ForEach-Object { "closing running copy $($_.FileVersion)"; $_ | Stop-Process -Force }
Start-Sleep -Milliseconds 800
"installing $((Get-Item $setup).VersionInfo.FileVersion) ..."
# WaitForExit on the setup process only: Start-Process -Wait would also wait for the app Setup launches
$p = Start-Process $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS' -PassThru
$p.WaitForExit()
"setup exit code: $($p.ExitCode)"
Start-Sleep 2
if (-not (Get-Process VagiiMouse -ErrorAction SilentlyContinue)) {
  Start-Process (Join-Path $env:LOCALAPPDATA 'Programs\VagiiMouse\VagiiMouse.exe') -ArgumentList '--tray'
  "started the installed app"
}
Start-Sleep 5
Get-Process VagiiMouse | ForEach-Object { "running: $($_.Path)  version $($_.FileVersion)" }
"--- sign-in task:"
$t = Get-ScheduledTask -TaskName 'Vagii Mouse' -ErrorAction SilentlyContinue
if ($t) {
  "  state: $($t.State)   trigger: $($t.Triggers[0].CimClass.CimClassName) user $($t.Triggers[0].UserId)   delay: '$($t.Triggers[0].Delay)'"
  "  runs: $($t.Actions[0].Execute) $($t.Actions[0].Arguments)"
} else { "  (none)" }
"--- Run key VagiiMouse value:"
$v = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).VagiiMouse
if ($v) { "  still there: $v" } else { "  removed" }
