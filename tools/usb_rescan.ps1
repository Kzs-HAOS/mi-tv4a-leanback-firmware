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

  for ($i = 1; $i -le 3; $i++) {
    "===== attempt $i : usb start ====="
    $o = RunCmd $sp "usb start" 15000
    $o.Trim()
    if ($o -match 'Storage Device\(s\) found' -and $o -notmatch '0 Storage Device') {
      "STORAGE FOUND on attempt $i"
      "===== usb dev 1 ====="
      (RunCmd $sp "usb dev 1" 5000).Trim()
      break
    }
    Start-Sleep -Seconds 2
  }
}
catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch { } }
