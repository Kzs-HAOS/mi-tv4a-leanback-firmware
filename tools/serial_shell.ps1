param([string]$Cmd = '', [int]$WaitMs = 3000)
$ErrorActionPreference = 'Continue'

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()

  # wake console
  $sp.Write("`r")
  Start-Sleep -Milliseconds 600
  $wake = $sp.ReadExisting()

  if ($Cmd) {
    # write byte-by-byte with small delay to avoid UART overrun / byte loss
    $line = "$Cmd`r"
    foreach ($ch in $line.ToCharArray()) {
      $sp.Write([string]$ch)
      Start-Sleep -Milliseconds 12
    }
    $buf = ''
    $end = (Get-Date).AddMilliseconds($WaitMs)
    while ((Get-Date) -lt $end) {
      Start-Sleep -Milliseconds 100
      try { $d = $sp.ReadExisting() } catch { $d = '' }
      if ($d) { $buf += $d }
    }
    "=== WAKE ==="
    $wake
    "=== CMD: $Cmd ==="
    $buf
  } else {
    # just listen for a while
    $buf = ''
    $end = (Get-Date).AddMilliseconds($WaitMs)
    while ((Get-Date) -lt $end) {
      Start-Sleep -Milliseconds 100
      try { $d = $sp.ReadExisting() } catch { $d = '' }
      if ($d) { $buf += $d }
    }
    "=== LISTEN ==="
    $buf
  }
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
