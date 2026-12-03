# Checks the diagnostics log in the packaged (Store-like) build: registers the dev package layout
# (obj\msix from store\build-msix.ps1, needs Developer Mode), starts it in the tray, asks it to save the
# log to Documents\Vagii Mouse (same as the tray item), checks the copy, then removes the package and
# restarts the normal install. Run from a real terminal (not a sandboxed shell).
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Add-Type -Namespace W -Name U -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
'@
$docs = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Vagii Mouse'
function Get-Saved { @(Get-ChildItem $docs -Filter 'vagii-mouse-diag-*.log' -ErrorAction SilentlyContinue) }
Get-Process VagiiMouse -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800
Get-AppxPackage VagiiMouse.Dev | Remove-AppxPackage
Add-AppxPackage -Register (Join-Path $root 'obj\msix\AppxManifest.xml')
$pkg = Get-AppxPackage VagiiMouse.Dev
try {
    "package: $($pkg.PackageFullName)"
    $before = (Get-Saved).Count
    Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!VagiiMouse" -ArgumentList '--tray'
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 20 -and $h -eq [IntPtr]::Zero; $i++) {
        Start-Sleep -Milliseconds 500
        $h = [W.U]::FindWindow('VagiiMouseWnd', [NullString]::Value)
    }
    "running: $((Get-Process VagiiMouse -ErrorAction SilentlyContinue).Path)"
    "window found: $($h -ne [IntPtr]::Zero)"
    [void][W.U]::PostMessage($h, 0x8000 + 20, [IntPtr]::Zero, [IntPtr]::Zero)
    Start-Sleep 3
    $saved = Get-Saved
    "saved copies before/after: $before / $($saved.Count)"
    $new = $saved | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($new) {
        "newest: $($new.FullName)"
        Get-Content $new.FullName -Tail 6
    }
} finally {
    Get-Process VagiiMouse -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 800
    Remove-AppxPackage $pkg.PackageFullName
    "removed test package"
    $installed = Join-Path $env:LOCALAPPDATA 'Programs\VagiiMouse\VagiiMouse.exe'
    if (Test-Path $installed) { Start-Process $installed -ArgumentList '--tray'; "restarted $installed" }
}
