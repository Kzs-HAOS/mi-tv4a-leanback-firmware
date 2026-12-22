$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

function RunCmd($p, $cmd, [int]$waitMs = 8000) {
  [void]$p.ReadExisting()
  $line = "$cmd`r"
  foreach ($ch in $line.ToCharArray()) {
    $p.Write([string]$ch)
    Start-Sleep -Milliseconds 12
  }
  $buf = ''
  $end = (Get-Date).AddMilliseconds($waitMs)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 80
    try { $d = $p.ReadExisting() } catch { $d = '' }
    if ($d) { $buf += $d }
  }
  return $buf
}

try {
  $sp.Open()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()

  # keep poking Enter until we see the prompt
  $wake = ''
  $end = (Get-Date).AddSeconds(20)
  while ((Get-Date) -lt $end) {
    $sp.Write("`r")
    Start-Sleep -Milliseconds 400
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) { $wake += $d }
    if ($wake -match 'txl_matrix#') { break }
  }
  $tail = if ($wake.Length -gt 500) { $wake.Substring($wake.Length-500) } else { $wake }
  Write-Output "=== WAKE (tail) ==="
  Write-Output $tail
  if ($wake -notmatch 'txl_matrix#') {
    Write-Output "FATAL: not at U-Boot prompt."
    return
  }
  # flush any stray chars (e.g. leftover '?') before issuing commands
  [void]$sp.ReadExisting()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()

  Write-Output "=== USB START ==="
  $us = RunCmd $sp 'usb start' 30000
  Write-Output $us
  if ($us -notmatch 'Storage Device\(s\) found|USB device') {
    Write-Output "WARN: usb start output unexpected, retrying once"
    Start-Sleep -Milliseconds 500
    Write-Output (RunCmd $sp 'usb start' 30000)
  }

  Write-Output "=== USB DEV 1 ==="
  Write-Output (RunCmd $sp 'usb dev 1' 10000)

  # read header (8 blocks) and verify fingerprint: ramdisk_size 0x1CE778 -> md word 001ce6ed
  Write-Output "=== USB READ HEADER ==="
  $h = RunCmd $sp 'usb read 0x1080000 0x11F000 0x8' 60000
  Write-Output $h
  if ($h -notmatch 'read: OK|blocks read: OK') { Write-Output "FATAL: header read failed"; return }

  Write-Output "=== HEADER DUMP ==="
  $hd = RunCmd $sp 'md 0x1080000 0x10' 8000
  Write-Output $hd
  if ($hd -notmatch 'ANDROID!' -or $hd -notmatch '006b32b7' -or $hd -notmatch '001ce6ed') {
    Write-Output "FATAL: header fingerprint mismatch (expect ANDROID!/006b32b7/001ce6ed)"
    return
  }
  Write-Output "HEADER_FINGERPRINT_OK"

  # full read: 0x4610 blocks (9183232 bytes)
  Write-Output "=== USB READ FULL (0x4610) ==="
  $r = RunCmd $sp 'usb read 0x1080000 0x11F000 0x4610' 240000
  Write-Output $r
  if ($r -notmatch 'read: OK|blocks read: OK') { Write-Output "FATAL: full read failed"; return }

  # write to eMMC boot partition, 0x4610 blocks
  Write-Output "=== MMC WRITE (0x11F000, 0x4610) ==="
  $w = RunCmd $sp 'mmc write 0x1080000 0x11F000 0x4610' 240000
  Write-Output $w
  if ($w -notmatch 'write: OK|blocks written: OK') { Write-Output "FATAL: mmc write failed"; return }

  # verify readback
  Write-Output "=== VERIFY readback ==="
  [void]$sp.ReadExisting(); Start-Sleep -Milliseconds 300; [void]$sp.ReadExisting()
  Write-Output (RunCmd $sp 'mmc read 0x1080000 0x11F000 0x8' 30000)
  $vd = RunCmd $sp 'md 0x1080000 0x10' 8000
  Write-Output $vd
  if ($vd -notmatch 'ANDROID!' -or $vd -notmatch '001ce6ed') {
    Write-Output "FATAL: readback fingerprint mismatch"
    return
  }
  Write-Output "VERIFY_OK"

  # boot
  Write-Output "=== BOOT ==="
  [void]$sp.ReadExisting(); Start-Sleep -Milliseconds 300; [void]$sp.ReadExisting()
  Write-Output (RunCmd $sp 'run storeboot' 5000)
  Write-Output "FLASH_STATIC_DONE"
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
