$ErrorActionPreference = 'Stop'
$path = '\\.\F:'
$img = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images\system.img'
$lba = 0x12D000
$off = [int64]$lba * 512

$data = [System.IO.File]::ReadAllBytes($img)
"IMG size: $($data.Length) bytes"

# write in 64MB chunks to avoid huge memory/lock
$chunk = 64 * 1024 * 1024
$w = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
$w.Seek($off, [System.IO.SeekOrigin]::Begin) | Out-Null
$pos = 0
while ($pos -lt $data.Length) {
  $len = [Math]::Min($chunk, $data.Length - $pos)
  $w.Write($data, $pos, $len)
  $pos += $len
  $pct = [math]::Round(100*$pos/$data.Length,1)
  "WROTE $pos / $($data.Length) ($pct%)"
}
$w.Flush()
$w.Close()
"WROTE system.img to LBA 0x$('{0:X}' -f $lba)"

# readback verify first 4KB magic (ext4 superblock at offset 1024)
$r = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
$r.Seek($off + 1024, [System.IO.SeekOrigin]::Begin) | Out-Null
$sb = New-Object byte[] 64
[void]$r.Read($sb, 0, 64)
$r.Close()
# ext4 superblock magic at sb+56 = 0x53EF
$mag = '{0:X2}{1:X2}' -f $sb[57], $sb[56]
"READBACK ext4 magic: 0x$mag (expect 53EF)"
