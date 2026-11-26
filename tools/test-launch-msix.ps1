# Packaged launch behaviour: registers obj\msix (Developer Mode), launches it twice from the
# Start-menu entry, reports seconds-since-sign-in and the launch log, then cleans up and
# restarts the normal install. Run from a real terminal.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Win {
  [DllImport("user32.dll")] public static extern IntPtr FindWindow(string c, IntPtr t);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
}
"@
Get-Process VagiiMouse -ErrorAction SilentlyContinue | ForEach-Object { "stopping running copy: $($_.Path)"; $_ | Stop-Process -Force }
Start-Sleep -Milliseconds 800
Add-AppxPackage -Register (Join-Path $root 'obj\msix\AppxManifest.xml')
$pkg = Get-AppxPackage VagiiMouse.Dev
$s = (Get-CimInstance Win32_LogonSession -Filter "LogonType=2 or LogonType=11" | Sort-Object StartTime -Descending | Select-Object -First 1).StartTime
"signed in at (approx): $s"
Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!VagiiMouse"
Start-Sleep 4
$h = [Win]::FindWindow('VagiiMouseWnd', [IntPtr]::Zero)
"first launch: window visible = $([Win]::IsWindowVisible($h))  (expected True: long after sign-in)"
Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!VagiiMouse"
Start-Sleep 3
"processes running: $(@(Get-Process VagiiMouse -ErrorAction SilentlyContinue).Count) (expected 1)"
$logs = @(Join-Path $env:LOCALAPPDATA 'VagiiMouse\launch.log') + @(Get-ChildItem (Join-Path $env:LOCALAPPDATA "Packages\$($pkg.PackageFamilyName)") -Recurse -Filter launch.log -ErrorAction SilentlyContinue | ForEach-Object FullName)
foreach ($l in $logs) { if (Test-Path $l) { "--- $l"; Get-Content $l -Tail 4 } }
Get-Process VagiiMouse -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800
Remove-AppxPackage $pkg.PackageFullName
"unregistered"
$installed = Join-Path $env:LOCALAPPDATA 'Programs\VagiiMouse\VagiiMouse.exe'
if (Test-Path $installed) { Start-Process $installed -ArgumentList '--tray'; "restarted $installed" }
