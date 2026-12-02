# When did Windows start each sign-in item after the last boot? Reads the real Run key and
# Explorer's startup log (Microsoft-Windows-Shell-Core/Operational, events 9707 start / 9708 end).
$boot = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
$logon = (Get-CimInstance Win32_LogonSession -Filter "LogonType=2 or LogonType=11" | Sort-Object StartTime -Descending | Select-Object -First 1).StartTime
"boot:    $boot"
"sign-in: $logon"
"--- real Run key (HKCU):"
(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').PSObject.Properties | Where-Object Name -notlike 'PS*' | ForEach-Object { "  $($_.Name) = $($_.Value)" }
"--- Startup-approved (disabled entries show a non-02 first byte):"
$ap = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' -ErrorAction SilentlyContinue
if ($ap) { $ap.PSObject.Properties | Where-Object Name -notlike 'PS*' | ForEach-Object { "  $($_.Name): first byte $('{0:x2}' -f $_.Value[0])" } }
"--- Explorer startup delay policy:"
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' -ErrorAction SilentlyContinue | Select-Object StartupDelayInMSec, WaitForIdleState | Format-List
"--- Run-key launches since boot (seconds after sign-in):"
try {
  Get-WinEvent -LogName 'Microsoft-Windows-Shell-Core/Operational' -ErrorAction Stop |
    Where-Object { $_.TimeCreated -ge $boot -and ($_.Id -eq 9707 -or $_.Id -eq 9708) } |
    Sort-Object TimeCreated |
    ForEach-Object {
      $what = if ($_.Id -eq 9707) { 'start' } else { 'done ' }
      "  +{0,6:N1}s  {1}  {2}" -f ($_.TimeCreated - $logon).TotalSeconds, $what, (($_.Properties | ForEach-Object Value) -join ' | ')
    }
} catch { "  couldn't read the Shell-Core log: $($_.Exception.Message)" }
"--- Vagii Mouse process:"
Get-Process VagiiMouse -ErrorAction SilentlyContinue | ForEach-Object { "  $($_.Path)  started +{0:N1}s after sign-in" -f ($_.StartTime - $logon).TotalSeconds }
