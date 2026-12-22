$ErrorActionPreference = 'Stop'
$path = '\\.\F:'
$img = 'C:\Users\Km070\WorkBuddy\2026-12-19-15-55-07\images\boot.img'
$lba = 0x11F000
$off = [int64]$lba * 512

$data = [System.IO.File]::ReadAllBytes($img)

# write with a Write handle
$w = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
$w.Seek($off, [System.IO.SeekOrigin]::Begin) | Out-Null
$w.Write($data, 0, $data.Length)
$w.Flush()
$w.Close()
"WROTE boot: $($data.Length) bytes @ LBA 0x$('{0:X}' -f $lba)"

# read back with a separate Read handle
$r = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
$r.Seek($off, [System.IO.SeekOrigin]::Begin) | Out-Null
$head = New-Object byte[] 4096
[void]$r.Read($head, 0, 4096)
$r.Close()
$magic = [System.Text.Encoding]::ASCII.GetString($head, 0, 8)
"READBACK magic @0x$('{0:X}' -f $lba): '$magic'"
"MAGIC_OK=$($magic -eq 'ANDROID!')"
