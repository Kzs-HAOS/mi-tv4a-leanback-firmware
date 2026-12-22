param([int]$Seconds = 20)
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 300
try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()   # drain, no send
  $buf = ''
  $end = (Get-Date).AddSeconds($Seconds)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 100
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) { $buf += $d }
  }
  "=== LISTEN $Seconds s, captured $($buf.Length) chars ==="
  $buf
} catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch {} }
