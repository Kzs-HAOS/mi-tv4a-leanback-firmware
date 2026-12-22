$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 300
$sp.WriteTimeout = 1000
try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()

  # Try a series of break keys, watching for prompt
  $keys = @(
    @{name='Ctrl+C'; bytes=@(3)},
    @{name='Ctrl+Z'; bytes=@(26)},
    @{name='ESC'; bytes=@(27)},
    @{name='Enter-burst x30'; bytes=@(13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13)},
    @{name='space-burst x30'; bytes=@(32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32,32)}
  )

  $hit = $false
  foreach ($k in $keys) {
    "=== SEND $($k.name) ==="
    $ba = [byte[]]$k.bytes
    $sp.Write($ba, 0, $ba.Length)
    Start-Sleep -Milliseconds 800
    $d = ''
    try { $d = $sp.ReadExisting() } catch { }
    $d = $d -replace 'read stick mem bad value!\s*',''
    if ($d.Trim()) { "RESP: $($d.Trim())" }
    if ($d -match 'txl_matrix#|Hit Enter|Amlogic|U-Boot') { $hit = $true; ">>> PROMPT DETECTED"; break }
  }
  if (-not $hit) { "NO BREAK - still looping" }
}
catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch {} }
