$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 200
$sp.WriteTimeout = 2000
$log = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\reboot_grab.log'
'' | Out-File $log -Encoding utf8

function WLog($m) { Add-Content $log -Value $m -Encoding utf8 }

try {
  $sp.Open()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()

  # send reboot byte-by-byte
  foreach ($ch in 'reboot'.ToCharArray()) {
    $sp.Write([string]$ch)
    Start-Sleep -Milliseconds 12
  }
  $sp.Write("`r")
  WLog "=== REBOOT SENT ==="
  Write-Output "REBOOT SENT, now grabbing U-Boot..."

  # Immediately blast Enter to catch the 1s autoboot window
  $buf = ''
  $deadline = (Get-Date).AddSeconds(30)
  $hit = $false
  while ((Get-Date) -lt $deadline) {
    $sp.Write("`r")
    Start-Sleep -Milliseconds 70
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) {
      $buf += $d
      WLog $d
      if ($buf -match 'txl_matrix#') { $hit = $true; break }
      if ($buf.Length -gt 6000) { $buf = $buf.Substring($buf.Length - 3000) }
    }
  }
  if ($hit) {
    Write-Output "GRAB_OK - got txl_matrix# prompt"
    WLog "GRAB_OK"
  } else {
    Write-Output "GRAB_FAIL - no prompt in 30s"
    WLog "GRAB_FAIL"
  }
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
