$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

function Drain($p, [int]$ms = 400) {
  [void]$p.ReadExisting()
  Start-Sleep -Milliseconds $ms
  [void]$p.ReadExisting()
}

function RunCmd($p, $cmd, [int]$waitMs = 8000) {
  Drain $p 500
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

  # wake to prompt
  $wake = ''
  $end = (Get-Date).AddSeconds(20)
  while ((Get-Date) -lt $end) {
    $sp.Write("`r")
    Start-Sleep -Milliseconds 400
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) { $wake += $d }
    if ($wake -match 'txl_matrix#') { break }
  }
  if ($wake -notmatch 'txl_matrix#') { Write-Output "FATAL: not at U-Boot"; return }
  Write-Output "PROMPT_OK"

  # verify readback from eMMC
  Write-Output "=== MMC READBACK ==="
  $r = RunCmd $sp 'mmc read 0x1080000 0x11F000 0x8' 20000
  Write-Output $r
  $d = RunCmd $sp 'md 0x1080000 0x10' 8000
  Write-Output $d
  if ($d -match 'ANDROID!' -and $d -match '006b32b7' -and $d -match '001ce6ed') {
    Write-Output "VERIFY_OK (boot.img.tcp in eMMC)"
  } else {
    Write-Output "VERIFY_FAILED - aborting boot"
    return
  }

  # boot
  Write-Output "=== BOOT ==="
  Drain $sp 500
  Write-Output (RunCmd $sp 'run storeboot' 5000)
  Write-Output "BOOT_ISSUED"
}
catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch {} }
