$ErrorActionPreference = 'Continue'

$Mode = 'probe'
if ($args.Count -gt 0) { $Mode = $args[0] }
$MaxChunks = 4
if ($args.Count -gt 1) { $MaxChunks = [int]$args[1] }

$root = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07'
$log = Join-Path $root 'flash_progress.log'
$state = Join-Path $root 'flash_done_offsets.txt'

function Log($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m" | Out-File -FilePath $log -Append -Encoding utf8 }

function RunCmd($p, $cmd, $successPattern, $maxMs) {
  [void]$p.ReadExisting()
  $p.Write("$cmd`r")
  $buf = ''
  $dl = (Get-Date).AddMilliseconds($maxMs)
  while ((Get-Date) -lt $dl) {
    Start-Sleep -Milliseconds 50
    $d = ''
    try { $d = $p.ReadExisting() } catch { }
    if ($d) { $buf = $buf + $d }
    if ($successPattern -and $buf -match $successPattern) { break }
    if ($buf -match 'ERROR|illegal|FAIL|wrong|Usage') { break }
  }
  return $buf
}

# eMMC / USB LBA are 1:1 (full-disk backup layout)
$bootLba = 0x11F000
$bootLen = 0xA000
$sysLba = 0x12D000
$sysLen = 0x200000
$chunk = 0x10000
$buf = '0x1080000'

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

try {
  $sp.Open()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()
  $sp.Write("`r"); Start-Sleep -Milliseconds 400; [void]$sp.ReadExisting()

  Log "=== MODE=$Mode ==="

  if ($Mode -eq 'probe') {
    $u = RunCmd $sp "usb start" "Storage" 20000
    Log "USB START: $($u.Trim())"
    $u2 = RunCmd $sp "usb dev 1" "59.4 GB" 5000
    Log "USB DEV: $($u2.Trim())"
    $t = RunCmd $sp "usb read $buf $('0x{0:X}' -f $bootLba) 0x1" 'blocks read' 20000
    Log "USB READ TEST(1 blk): $($t.Trim())"
    $mr = RunCmd $sp "mmc read $buf $('0x{0:X}' -f $bootLba) 0x8" 'blocks read: OK|blocks written: OK' 30000
    Log "MMC READ TEST(8 blk): $($mr.Trim())"
  }
  elseif ($Mode -eq 'boot') {
    $u = RunCmd $sp "usb start" "Storage" 20000
    if ($u -notmatch 'Storage') { Log "USB START FAILED: $($u.Trim())"; throw "usb start failed" }
    $u2 = RunCmd $sp "usb dev 1" "59.4 GB" 5000
    if ($u2 -notmatch '59.4 GB') { Log "USB DEV NOT READY: $($u2.Trim())"; throw "usb dev failed" }
    $bl = '0x{0:X}' -f $bootLba
    $bn = '0x{0:X}' -f $bootLen
    $r = RunCmd $sp "usb read $buf $bl $bn" 'blocks read: OK|blocks written: OK' 180000
    Log "BOOT USB READ: $($r.Trim())"
    if ($r -notmatch 'blocks read: OK|blocks written: OK') { throw "boot usb read failed" }
    $w = RunCmd $sp "mmc write $buf $bl $bn" 'blocks written: OK' 180000
    Log "BOOT MMC WRITE: $($w.Trim())"
    if ($w -notmatch 'blocks written: OK') { throw "boot mmc write failed" }
    Log "=== BOOT DONE ==="
  }
  elseif ($Mode -eq 'system' -or $Mode -eq 'resume') {
    $u = RunCmd $sp "usb start" "Storage" 20000
    if ($u -notmatch 'Storage') { Log "USB START FAILED: $($u.Trim())"; throw "usb start failed" }
    $u2 = RunCmd $sp "usb dev 1" "59.4 GB" 5000
    if ($u2 -notmatch '59.4 GB') { Log "USB DEV NOT READY: $($u2.Trim())"; throw "usb dev failed" }

    $done = @{}
    if (Test-Path $state) {
      foreach ($line in (Get-Content $state)) {
        $v = $line.Trim()
        if ($v -match '^0x[0-9A-Fa-f]+$') { $done[$v] = $true }
      }
    }

    $nChunks = [int]($sysLen / $chunk)
    $processed = 0
    for ($i = 0; $i -lt $nChunks -and $processed -lt $MaxChunks; $i++) {
      $off = $sysLba + $i * $chunk
      $oh = '0x{0:X}' -f $off
      if ($done.ContainsKey($oh)) { continue }
      $lh = '0x{0:X}' -f $chunk
      $r = RunCmd $sp "usb read $buf $oh $lh" 'blocks read: OK|blocks written: OK' 180000
      if ($r -notmatch 'blocks read: OK|blocks written: OK') { Log "READFAIL off=$oh :: $($r.Trim())"; continue }
      $w = RunCmd $sp "mmc write $buf $oh $lh" 'blocks written: OK' 180000
      if ($w -notmatch 'blocks written: OK') { Log "WRITEFAIL off=$oh :: $($w.Trim())"; continue }
      Add-Content $state $oh
      $processed++
      Log "OK [$i/$nChunks] off=$oh len=$lh pct=$([math]::Round(100*($i+1)/$nChunks,1))%"
    }
    Log "=== SYSTEM BATCH END processed=$processed ==="
  }
  elseif ($Mode -eq 'verify') {
    # read back first blocks of boot and system into memory, dump magic via md5-like check is not available;
    # just confirm read OK from eMMC
    $bl = '0x{0:X}' -f $bootLba
    $r1 = RunCmd $sp "mmc read $buf $bl 0x8" 'blocks read: OK|blocks written: OK' 30000
    Log "VERIFY BOOT eMMC READ: $($r1.Trim())"
    $sl = '0x{0:X}' -f $sysLba
    $r2 = RunCmd $sp "mmc read $buf $sl 0x8" 'blocks read: OK|blocks written: OK' 30000
    Log "VERIFY SYSTEM eMMC READ: $($r2.Trim())"
  }
}
catch {
  Log "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
