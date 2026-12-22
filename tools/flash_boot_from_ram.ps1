$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

function RunCmd($p, $cmd, [int]$waitMs = 8000) {
  [void]$p.ReadExisting()
  $line = "$cmd`r"
  foreach ($ch in $line.ToCharArray()) {
    $p.Write([string]$ch)
    Start-Sleep -Milliseconds 10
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
  $sp.Write("`r")
  Start-Sleep -Milliseconds 500
  [void]$sp.ReadExisting()

  # boot.img.root2: 9103360 bytes = 0x8AE800, blocks 17780 = 0x4574, loaded at 0x200000
  Write-Output "=== WRITE eMMC boot (0x11F000, 0x4574 blocks) ==="
  Write-Output (RunCmd $sp 'mmc write 0x200000 0x11F000 0x4574' 120000)

  Write-Output "=== VERIFY first 8 blocks back ==="
  Write-Output (RunCmd $sp 'mmc read 0x1080000 0x11F000 0x8' 30000)

  Write-Output "=== BOOT ==="
  Write-Output (RunCmd $sp 'run storeboot' 5000)
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
