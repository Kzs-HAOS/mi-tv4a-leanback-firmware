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
  $sp.Write("`r")
  Start-Sleep -Milliseconds 500
  [void]$sp.ReadExisting()

  Write-Output "=== INSTALL SU TO /system ==="
  $c = 'su -c "mount -o remount,rw /system; cp /sbin/su /system/xbin/su; cp /sbin/su /system/bin/su; chmod 4755 /system/xbin/su /system/bin/su; chown root:root /system/xbin/su /system/bin/su; mount -o remount,ro /system; echo INSTALL_DONE"'
  Write-Output (RunCmd $sp $c 15000)

  Write-Output "=== VERIFY ==="
  Write-Output (RunCmd $sp 'ls -l /system/xbin/su /system/bin/su' 6000)
  Write-Output (RunCmd $sp '/system/xbin/su -c "id; echo XBIN_ROOT_OK"' 8000)
  Write-Output (RunCmd $sp '/system/bin/su -c "id; echo BIN_ROOT_OK"' 8000)
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
