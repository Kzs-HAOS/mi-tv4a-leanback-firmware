param([string]$Text = '', [int]$WaitMs = 8000)
$ErrorActionPreference = 'Continue'

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

function Send-Cmd($port, $cmd, $waitMs) {
  [void]$port.ReadExisting()
  $line = "$cmd`r"
  foreach ($ch in $line.ToCharArray()) {
    $port.Write([string]$ch)
    Start-Sleep -Milliseconds 12
  }
  $buf = ''
  $end = (Get-Date).AddMilliseconds($waitMs)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 100
    try { $d = $port.ReadExisting() } catch { $d = '' }
    if ($d) { $buf += $d }
  }
  return $buf
}

try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()
  $sp.Write("`r")
  Start-Sleep -Milliseconds 500
  [void]$sp.ReadExisting()

  $null = Send-Cmd $sp 'uiautomator dump /data/local/tmp/ui_find.xml' 6000
  $raw = Send-Cmd $sp 'base64 /data/local/tmp/ui_find.xml' $WaitMs

  $lines = $raw -split "`r?`n"
  $b64lines = $lines | Where-Object { $_ -match '^[A-Za-z0-9+/]{16,}={0,2}$' }
  $b64 = ($b64lines -join '')
  if (-not $b64) { throw 'no base64 payload captured' }
  $pad = '=' * ((4 - $b64.Length % 4) % 4)
  $bytes = [Convert]::FromBase64String($b64 + $pad)
  $xml = [Text.Encoding]::UTF8.GetString($bytes)

  $nodes = [regex]::Matches($xml, '<node\b[^>]*?/>')
  $found = $false
  foreach ($n in $nodes) {
    $tag = $n.Value
    $tm = [regex]::Match($tag, 'text="([^"]*)"')
    $bm = [regex]::Match($tag, 'bounds="([^"]*)"')
    $txt = if ($tm.Success) { $tm.Groups[1].Value } else { '' }
    $bd = if ($bm.Success) { $bm.Groups[1].Value } else { '' }
    if ($Text -and $txt -like "*$Text*") {
      "MATCH: text='$txt' bounds=$bd"
      $found = $true
    } elseif (-not $Text -and $txt) {
      "NODE: text='$txt' bounds=$bd"
    }
  }
  if ($Text -and -not $found) { "NOT FOUND: $Text" }
  "TOTAL NODES: $($nodes.Count)"
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
