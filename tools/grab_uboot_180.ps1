$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 200
$sp.WriteTimeout = 1000
$log = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\grab_uboot.log'
'' | Out-File $log -Encoding utf8

try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()

  $buf = ''
  $deadline = (Get-Date).AddSeconds(180)
  $hit = $false
  while ((Get-Date) -lt $deadline) {
    # blast Enter repeatedly
    $sp.Write("`r")
    Start-Sleep -Milliseconds 60
    try { $d = $sp.ReadExisting() } catch { $d = '' }
    if ($d) {
      $buf += $d
      Add-Content $log -Value $d -Encoding utf8
      if ($buf -match 'txl_matrix#') { $hit = $true; break }
      # keep buffer bounded
      if ($buf.Length -gt 4000) { $buf = $buf.Substring($buf.Length - 2000) }
    }
  }
  if ($hit) {
    "GRAB_OK - got txl_matrix# prompt"
  } else {
    "GRAB_FAIL - no prompt in 180s"
    "=== tail ==="
    Get-Content $log -Tail 25 -Encoding utf8
  }
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
