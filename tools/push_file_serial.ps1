param(
  [string]$LocalFile,
  [string]$RemoteFile = '/data/local/tmp/payload.bin',
  [int]$ChunkSize = 120
)
$ErrorActionPreference = 'Stop'

$sp = New-Object System.IO.Ports.SerialPort 'COM15',115200,0,8,1
$sp.ReadTimeout = 500
$sp.WriteTimeout = 5000

function Send-Cmd($port, $cmd, [int]$waitMs = 600) {
  [void]$port.ReadExisting()
  $line = "$cmd`r"
  foreach ($ch in $line.ToCharArray()) {
    $port.Write([string]$ch)
    Start-Sleep -Milliseconds 12
  }
  $buf = ''
  $end = (Get-Date).AddMilliseconds($waitMs)
  while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds 50
    try { $d = $port.ReadExisting() } catch { $d = '' }
    if ($d) { $buf += $d }
  }
  return $buf
}

$bytes = [IO.File]::ReadAllBytes($LocalFile)
$b64 = [Convert]::ToBase64String($bytes)
$tmp = "$RemoteFile.b64"

try {
  $sp.Open()
  Start-Sleep -Milliseconds 200
  [void]$sp.ReadExisting()
  $sp.Write("`r")
  Start-Sleep -Milliseconds 500
  [void]$sp.ReadExisting()

  $null = Send-Cmd $sp ": > $tmp" 500
  $total = $b64.Length
  for ($i = 0; $i -lt $total; $i += $ChunkSize) {
    $len = [Math]::Min($ChunkSize, $total - $i)
    $chunk = $b64.Substring($i, $len)
    $null = Send-Cmd $sp "printf %s '$chunk' >> $tmp" 350
    Write-Output "SENT $i / $total"
  }
  $null = Send-Cmd $sp "base64 -d $tmp > $RemoteFile" 2000
  $r = Send-Cmd $sp "ls -l $RemoteFile; md5sum $RemoteFile" 2500
  Write-Output "=== REMOTE ==="
  Write-Output $r
  Write-Output "=== LOCAL MD5 ==="
  $md5 = [System.Security.Cryptography.MD5]::Create().ComputeHash($bytes)
  Write-Output (($md5 | ForEach-Object { $_.ToString('x2') }) -join '')
}
catch {
  "FATAL: $($_.Exception.Message)"
}
finally {
  try { $sp.Close() } catch { }
}
