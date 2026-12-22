$ErrorActionPreference = 'Continue'
$log = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\flash_progress.log'
function Log($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m" | Out-File -FilePath $log -Append -Encoding utf8 }
function RunCmd($p, $cmd, $pattern, $maxMs) {
  [void]$p.ReadExisting()
  $p.Write("$cmd`r")
  $buf = ''
  $dl = (Get-Date).AddMilliseconds($maxMs)
  while ((Get-Date) -lt $dl) {
    Start-Sleep -Milliseconds 50
    $d = ''
    try { $d = $p.ReadExisting() } catch { }
    if ($d) { $buf += $d }
    if ($pattern -and $buf -match $pattern) { break }
    if ($buf -match 'ERROR|illegal|FAIL|wrong|Usage|bad value') { break }
  }
  return $buf
}

$buf = '0x1080000'
$bl = '0x11F000'
$bn = '0xA000'

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

try {
  $sp.Open()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()
  $sp.Write("`r"); Start-Sleep -Milliseconds 400; [void]$sp.ReadExisting()

  Log "=== FLASH_BOOT_NOW ==="

  # confirm current usb device is the 59.4GB stick (no re-init)
  $d = RunCmd $sp "usb dev 1" '59.4 GB' 6000
  Log "USB DEV CHECK: $($d.Trim())"
  if ($d -notmatch '59.4 GB') { Log "FATAL: usb dev not ready"; throw "usb not ready" }

  # read boot.img from USB into RAM
  $r = RunCmd $sp "usb read $buf $bl $bn" 'blocks read: OK|blocks written: OK' 180000
  Log "USB READ: $($r.Trim())"
  if ($r -notmatch 'blocks read: OK|blocks written: OK') { Log "FATAL: usb read failed"; throw "usb read failed" }

  # write RAM into eMMC boot partition
  $w = RunCmd $sp "mmc write $buf $bl $bn" 'blocks written: OK' 180000
  Log "MMC WRITE: $($w.Trim())"
  if ($w -notmatch 'blocks written: OK') { Log "FATAL: mmc write failed"; throw "mmc write failed" }

  Log "=== FLASH_BOOT_NOW DONE ==="
  "BOOT_FLASH_OK"
}
catch { Log "FATAL: $($_.Exception.Message)"; "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch { } }
