# Shows how Vagii Mouse is set to start with Windows: the sign-in task and any Run-key value.
$t = Get-ScheduledTask -TaskName 'Vagii Mouse' -ErrorAction SilentlyContinue
if ($t) { "sign-in task: $($t.State) -> $($t.Actions[0].Execute) $($t.Actions[0].Arguments)" } else { "sign-in task: none" }
$v = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).VagiiMouse
if ($v) { "Run key: still there: $v" } else { "Run key: no VagiiMouse entry" }
Get-Process VagiiMouse -ErrorAction SilentlyContinue | ForEach-Object { "running: $($_.FileVersion)  $($_.Path)" }
