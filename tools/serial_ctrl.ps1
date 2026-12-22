param([string]$Key = 'ctrlc', [int]$WaitMs = 2000)
$ErrorActionPreference = 'Continue'
$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000
try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()
  switch ($Key) {
    'ctrlc' { $sp.Write([char]3) }
    'ctrlz' { $sp.Write([char]26) }
    'enter' { $sp.Write("`r") }
  }
  Start-Sleep -Milliseconds 300
  $sp.Write("echo CLEAN_OK`r")
  Start-Sleep -Milliseconds $WaitMs
  "=== OUT ==="
  $sp.ReadExisting()
}
catch { "FATAL: $($_.Exception.Message)" }
finally { try { $sp.Close() } catch { } }
