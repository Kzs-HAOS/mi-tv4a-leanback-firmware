$ErrorActionPreference = 'Stop'
$outDir = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$path = '\\.\F:'
$fs = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)

function Extract($fs, $lba, $sectors, $dest) {
  $chunk = 8192  # sectors per chunk (4MB)
  $total = $sectors
  $done = 0
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $file = [System.IO.File]::Open($dest, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
  try {
    while ($done -lt $total) {
      $n = [Math]::Min($chunk, $total - $done)
      $bytes = New-Object byte[] ($n * 512)
      $fs.Seek(([int64]$lba + $done) * 512, [System.IO.SeekOrigin]::Begin) | Out-Null
      $read = $fs.Read($bytes, 0, $bytes.Length)
      if ($read -ne $bytes.Length) { throw "Short read at sector $done" }
      $file.Write($bytes, 0, $bytes.Length)
      $done += $n
      if ($done % (8192*16) -eq 0) {
        "  $dest : $done / $total sectors ($([math]::Round(100*$done/$total,1))%)"
      }
    }
  } finally { $file.Close() }
  $sz = (Get-Item $dest).Length
  "DONE $dest : $sz bytes in $([math]::Round($sw.Elapsed.TotalSeconds,1))s"
}

# boot: LBA 0x11F000, 0xA000 sectors (20MB)
Extract $fs 0x11F000 0xA000 "$outDir\boot.img"
# system: LBA 0x12D000, 0x200000 sectors (1GB)
Extract $fs 0x12D000 0x200000 "$outDir\system.img"

$fs.Close()
"ALL EXTRACTED"
