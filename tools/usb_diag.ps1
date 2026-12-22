$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 300
$sp.WriteTimeout = 5000

function RunCmd($p, $cmd, $maxMs) {
  [void]$p.ReadExisting()
  $p.Write("$cmd`r")
  $buf = ''
  $dl = (Get-Date).AddMilliseconds($maxMs)
  while ((Get-Date) -lt $dl) {
    Start-Sleep -Milliseconds 50
    $d = ''
    try { $d = $p.ReadExisting() } catch { }
    if ($d) { $buf += $d }
    if ($buf -match 'txl_matrix#') { break }
  }
  return $buf
}

try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()
  $sp.Write("`r"); Start-Sleep -Milliseconds 300; [void]$sp.ReadExisting()

  "===== usb reset ====="
  (RunCmd $sp "usb reset" 15000).Trim()
  "===== usb start ====="
  (RunCmd $sp "usb start" 15000).Trim()
  "===== usb dev 0 ====="
  (RunCmd $sp "usb dev 0" 5000).Trim()
  "===== usb dev 1 ====="
  (RunCmd $sp "usb dev 1" 5000).Trim()
  "===== usb tree ====="
  (RunCmd $sp "usb tree" 10000).Trim()
}
catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch { } }
