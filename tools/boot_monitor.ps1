param([int]$Seconds = 360)
$ErrorActionPreference = 'Continue'

$root = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07'
$log = Join-Path $root 'firstboot.log'
if (Test-Path $log) { Remove-Item $log -Force }

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

$all = New-Object System.Text.StringBuilder

try {
  $sp.Open()
  Start-Sleep -Milliseconds 300
  [void]$sp.ReadExisting()
  $sp.Write("run storeboot`r")
  [System.IO.File]::AppendAllText($log, "=== SENT run storeboot at $(Get-Date -Format 'HH:mm:ss') ===`n")

  $end = (Get-Date).AddSeconds($Seconds)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 100
    $d = ''
    try { $d = $sp.ReadExisting() } catch { }
    if ($d) {
      [void]$all.Append($d)
      [System.IO.File]::AppendAllText($log, $d)
    }
  }
}
catch {
  [System.IO.File]::AppendAllText($log, "`n=== FATAL: $($_.Exception.Message) ===`n")
}
finally {
  try { $sp.Close() } catch { }
}

$text = $all.ToString()
"=== CAPTURED $($text.Length) chars ==="
foreach ($k in @('ANDROID!','Linux version','init:','zygote','SurfaceFlinger','bootanim','sys.boot_completed','Leanback','txl_matrix','systemoff')) {
  $cnt = ([regex]::Matches($text, [regex]::Escape($k))).Count
  "$k : $cnt"
}
"=== TAIL 2500 ==="
if ($text.Length -gt 2500) { $text.Substring($text.Length - 2500) } else { $text }
