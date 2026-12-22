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

  # keep poking Enter until we actually see the prompt
  $wake = ''
  $end = (Get-Date).AddSeconds(15)
  while ((Get-Date) -lt $end) {
    $sp.Write("`r")
    Start-Sleep -Milliseconds 400
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) { $wake += $d }
    if ($wake -match 'txl_matrix#') { break }
  }
  Write-Output "=== WAKE (last 800 chars) ==="
  $tail = if ($wake.Length -gt 800) { $wake.Substring($wake.Length-800) } else { $wake }
  Write-Output $tail
  if ($wake -notmatch 'txl_matrix#') {
    Write-Output "FATAL: not at U-Boot prompt after 15s."
    return
  }

  # ensure USB device 1 is current
  Write-Output "=== USB DEV 1 ==="
  $dv = RunCmd $sp 'usb dev 1' 10000
  Write-Output $dv

  # read first 8 blocks (header) from USB LBA 0x11F000 into RAM 0x1080000
  Write-Output "=== USB READ HEADER (8 blocks) ==="
  $h = RunCmd $sp 'usb read 0x1080000 0x11F000 0x8' 60000
  Write-Output $h
  if ($h -notmatch 'read: OK|blocks read: OK|blocks written: OK') {
    Write-Output "FATAL: usb header read failed"
    return
  }

  # dump header words to verify fingerprint
  Write-Output "=== HEADER DUMP ==="
  $hd = RunCmd $sp 'md 0x1080000 0x10' 8000
  Write-Output $hd
  if ($hd -notmatch 'ANDROID!' -or $hd -notmatch '006b32b7') {
    Write-Output "FATAL: header fingerprint mismatch - USB may not contain boot.img.final"
    return
  }
  Write-Output "HEADER_FINGERPRINT_OK"

  # read full image: 0x444C blocks (8951808 bytes)
  Write-Output "=== USB READ FULL (0x444C blocks) ==="
  $r = RunCmd $sp 'usb read 0x1080000 0x11F000 0x444C' 240000
  Write-Output $r
  if ($r -notmatch 'read: OK|blocks read: OK|blocks written: OK') {
    Write-Output "FATAL: usb full read failed"
    return
  }

  # write to eMMC boot partition LBA 0x11F000, 0x444C blocks
  Write-Output "=== MMC WRITE eMMC boot (0x11F000, 0x444C blocks) ==="
  $w = RunCmd $sp 'mmc write 0x1080000 0x11F000 0x444C' 240000
  Write-Output $w
  if ($w -notmatch 'write: OK|blocks written: OK') {
    Write-Output "FATAL: mmc write failed"
    return
  }

  # verify by reading back first 8 blocks
  Write-Output "=== VERIFY readback 8 blocks ==="
  Write-Output (RunCmd $sp 'mmc read 0x1080000 0x11F000 0x8' 30000)
  $vd = RunCmd $sp 'md 0x1080000 0x10' 8000
  Write-Output $vd
  if ($vd -notmatch 'ANDROID!' -or $vd -notmatch '006b32b7') {
    Write-Output "FATAL: readback fingerprint mismatch"
    return
  }
  Write-Output "VERIFY_OK"

  # boot
  Write-Output "=== BOOT (run storeboot) ==="
  Write-Output (RunCmd $sp 'run storeboot' 5000)
  Write-Output "FLASH_FINAL_DONE"
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
